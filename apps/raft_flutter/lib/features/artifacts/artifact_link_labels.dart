// A framed page's bare links to other Artifacts, shown with each target's live title
// (#proj-workspace:#336; Porthole P151 `linkLabels`).
//
// Source: packages/web/src/apps/artifacts/artifactLinkLabels.ts and useArtifactLinkLabels.ts at
// v1.45.0-source.1 (8a89bcc6), shared webArtifactsContract.ts `ArtifactWebLinks` /
// `ArtifactContentLink`, and Porthole 0.23.0 `LINK_LABEL_LIMITS`. The page reads every label, so
// only what the links route says this reader may see goes in, and only where the version's author
// sees the target too: a title for `ok`, a word of Raft's for `deleted` and `unavailable`.

/// Porthole `LINK_LABEL_LIMITS`: the most labels, and the longest text, a frame takes.
const artifactLinkLabelsMax = 500;
const artifactLinkLabelTextMax = 300;

/// What a link names for the reader who asked (shared `ArtifactLinkTarget`).
sealed class ArtifactLinkTarget {
  const ArtifactLinkTarget();

  static ArtifactLinkTarget? parse(Object? json) {
    if (json is! Map) return null;
    return switch (json['state']) {
      'ok' => switch ((json['title'], json['kind'])) {
        (final String title, final String kind) => ArtifactLinkOk(
          title: title,
          kind: kind,
          versionExists: switch (json['versionExists']) {
            final bool exists => exists,
            _ => null,
          },
        ),
        _ => null,
      },
      'deleted' => const ArtifactLinkDeleted(),
      'unavailable' => const ArtifactLinkUnavailable(),
      _ => null,
    };
  }
}

class ArtifactLinkOk extends ArtifactLinkTarget {
  const ArtifactLinkOk({
    required this.title,
    required this.kind,
    this.versionExists,
  });
  final String title, kind;

  /// For a link that pins a version: whether the reader can open it.
  final bool? versionExists;
}

class ArtifactLinkDeleted extends ArtifactLinkTarget {
  const ArtifactLinkDeleted();
}

class ArtifactLinkUnavailable extends ArtifactLinkTarget {
  const ArtifactLinkUnavailable();
}

/// One link of a version to another Artifact (shared `ArtifactContentLink`).
class ArtifactContentLink {
  const ArtifactContentLink({
    required this.href,
    required this.bare,
    required this.version,
    required this.target,
    required this.authorSees,
  });

  /// Null for a link not of the route's shape: it is left as the page wrote it.
  static ArtifactContentLink? parse(Object? json) {
    if (json is! Map) return null;
    final href = json['href'], version = json['version'];
    final target = ArtifactLinkTarget.parse(json['target']);
    if (href is! String || target == null) return null;
    if (version != null && version is! int) return null;
    return ArtifactContentLink(
      href: href,
      bare: json['bare'] == true,
      version: version as int?,
      target: target,
      authorSees: json['authorSees'] == true,
    );
  }

  /// WHATWG-normalised, as the page's `a.href` reads: what the frame matches links by.
  final String href;

  /// Its text is its own address: the only links the viewer relabels.
  final bool bare;

  /// The version it pins (`/v/<n>`), or null for the current one.
  final int? version;
  final ArtifactLinkTarget target;

  /// Whether the version's author sees the target now (absent reads as no).
  final bool authorSees;
}

/// A version's links (shared `ArtifactWebLinks`; the public route answers the same shape).
class ArtifactContentLinks {
  const ArtifactContentLinks({required this.version, required this.links});

  /// Null for an answer that isn't the route's: nothing is labelled.
  static ArtifactContentLinks? parse(Object? json) {
    if (json is! Map) return null;
    final version = json['version'], links = json['links'];
    if (version is! int || links is! List) return null;
    return ArtifactContentLinks(
      version: version,
      links: [for (final each in links) ?ArtifactContentLink.parse(each)],
    );
  }

  final int version;
  final List<ArtifactContentLink> links;
}

/// Porthole's `LinkLabel`, as the wrapper page hands it to `display.links.label`.
class ArtifactLinkLabel {
  const ArtifactLinkLabel({
    required this.href,
    required this.text,
    required this.tag,
  });
  final String href, text, tag;

  Map<String, String> toJson() => {'href': href, 'text': text, 'tag': tag};
}

/// The words for a target the reader can't open, in the reader's language.
typedef ArtifactLinkLabelWords = ({String deleted, String unavailable});

const _tagPrefix = 'artifact-';

/// Porthole's tag is `[a-z0-9-]{1,32}`.
const _tagMax = 32;
final _notTagCharacter = RegExp('[^a-z0-9-]');

/// The tag for a target of [kind]: `artifact-<kind>`, held to Porthole's tag characters.
String artifactLinkTag(String kind) {
  var name = kind.toLowerCase().replaceAll(_notTagCharacter, '');
  if (name.length > _tagMax - _tagPrefix.length) {
    name = name.substring(0, _tagMax - _tagPrefix.length);
  }
  return '$_tagPrefix${name.isEmpty ? 'other' : name}';
}

/// [title] and [suffix] within Porthole's longest text, the title cut (with an ellipsis) where
/// it must be, never through a surrogate pair.
String _fitted(String title, String suffix) {
  final room = artifactLinkLabelTextMax - suffix.length;
  if (title.length <= room) return '$title$suffix';
  var cut = title.substring(0, room - 1);
  final last = cut.codeUnitAt(cut.length - 1);
  if (last >= 0xD800 && last <= 0xDBFF) cut = cut.substring(0, cut.length - 1);
  return '$cut…$suffix';
}

/// One link's label, or null for a link the viewer leaves as the page wrote it.
ArtifactLinkLabel? artifactLinkLabel(
  ArtifactContentLink link,
  ArtifactLinkLabelWords words,
) {
  if (!link.bare || !link.authorSees) return null;
  final href = link.href;
  switch (link.target) {
    case ArtifactLinkDeleted():
      return ArtifactLinkLabel(
        href: href,
        text: words.deleted,
        tag: 'artifact-deleted',
      );
    case ArtifactLinkUnavailable():
      return ArtifactLinkLabel(
        href: href,
        text: words.unavailable,
        tag: 'artifact-unavailable',
      );
    case ArtifactLinkOk(:final title, :final kind, :final versionExists):
      if (versionExists == false) return null;
      final shown = title.trim();
      if (shown.isEmpty) return null;
      final version = link.version;
      return ArtifactLinkLabel(
        href: href,
        text: _fitted(shown, version == null ? '' : ' · v$version'),
        tag: artifactLinkTag(kind),
      );
  }
}

/// The labels for a version's links: one per address (the first that makes one), at most
/// Porthole's limit.
List<ArtifactLinkLabel> artifactLinkLabels(
  List<ArtifactContentLink> links,
  ArtifactLinkLabelWords words,
) {
  final labels = <ArtifactLinkLabel>[];
  final labelled = <String>{};
  for (final link in links) {
    if (labels.length >= artifactLinkLabelsMax) break;
    if (labelled.contains(link.href)) continue;
    final label = artifactLinkLabel(link, words);
    if (label == null) continue;
    labelled.add(link.href);
    labels.add(label);
  }
  return labels;
}
