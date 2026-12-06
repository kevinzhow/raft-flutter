// Share: who can open the Artifact and every way of passing it on, in one
// panel (Web 1.45 #proj-workspace:#375, #435).
//
// Source: packages/web/src/apps/artifacts/{ArtifactShareMenu.tsx,
// artifactShareFile.ts, webShareFiles.ts, artifactEmbed.ts,
// ArtifactScopeLabel.tsx} at raft-source-8a89bcc6d014 (Web 1.45).
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart' show UploadCancellation;
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/recipes.dart' show RaftSelectRecipeChrome;

import 'artifact_abuse_report.dart' show artifactReadsAsOutsider;
import 'artifact_models.dart';
import 'artifact_sharing_api.dart';
import 'artifact_text.dart';
import 'artifact_viewer_actions.dart' show artifactMimeType;

/// Larger files are not offered to Send as file (Web
/// `ARTIFACT_SHARE_MAX_BYTES`).
const artifactShareMaxBytes = 50 * 1024 * 1024;

/// How Share offers the embed code (Web `offersEmbed`): copied at once, or
/// after the reader confirms turning link sharing on.
enum ArtifactEmbedOffer { copy, shareFirst }

/// Web `offersEmbed`: the deployment serves embeds ([origin]), the version is
/// a kind the embed page frames, the reader is of the Artifact's own server,
/// and it is public or the reader may make it public.
ArtifactEmbedOffer? artifactEmbedOffer(
  String? origin,
  ArtifactViewerData data,
) {
  if (origin == null ||
      !data.card.kind.framed ||
      artifactReadsAsOutsider(data.card)) {
    return null;
  }
  if (data.card.home.kind == 'public') return ArtifactEmbedOffer.copy;
  return data.capabilities.changeHome ? ArtifactEmbedOffer.shareFirst : null;
}

/// An Artifact id (Web `artifactEmbedUrl`'s check).
final _artifactId = RegExp(r'^pt_[0-9a-z-]+$', caseSensitive: false);

/// Web `artifactEmbedCode`: the embed page in a full-width iframe named by
/// the title; null when [id] is not an Artifact id.
String? artifactEmbedCode(String origin, String id, String title) {
  if (!_artifactId.hasMatch(id)) return null;
  String attribute(String text) => text
      .replaceAll('&', '&amp;')
      .replaceAll('"', '&quot;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
  return '<iframe src="${attribute('$origin/$id')}" '
      'title="${attribute(title)}" width="100%" height="600" '
      'style="border:0" loading="lazy"></iframe>';
}

/// Web `artifactShareTarget` (with `readsInOwnServer`): the file Send as file
/// hands over, only for a single-file Artifact that is not an HTML page, of at
/// most [artifactShareMaxBytes]. A page's one file arrives broken without its
/// sibling assets.
ArtifactFile? artifactShareTarget(ArtifactViewerData data) {
  if (artifactReadsAsOutsider(data.card) || data.files.length != 1) {
    return null;
  }
  final file = data.files.single;
  if (file.sizeBytes > artifactShareMaxBytes ||
      data.card.kind == ArtifactKind.html ||
      file.kind == ArtifactKind.html ||
      artifactMimeType(file.name) == 'text/html') {
    return null;
  }
  return file;
}

const _homeOrder = ['conversation', 'server', 'public'];

/// Web `artifactVisibility`: the homes Who can open offers, in order, the
/// current one among them; null where there is nowhere else to move it.
List<String>? artifactShareScopes(ArtifactViewerData data) {
  final home = data.card.home.kind;
  final at = _homeOrder.indexOf(home);
  final caps = data.capabilities;
  final original = caps.narrowHome ? data.originalConversationId : null;
  final unpublishable = home == 'public' && caps.unpublish;
  final options = [
    for (final (index, kind) in _homeOrder.indexed)
      if (index == at ||
          index > at && caps.changeHome ||
          index < at &&
              (kind == 'conversation'
                  ? original != null
                  : caps.narrowHome || unpublishable))
        kind,
  ];
  return options.length < 2 ? null : options;
}

/// What Share shows: the viewer's data, so a move made from it shows here at
/// once, and the deployment's embed origin, which may be read after the panel
/// opened.
typedef ArtifactShareModel = ({ArtifactViewerData data, String? embedOrigin});

/// The Share surface: a sheet on a phone, a dialog card wider up.
RaftPresentedRoute<void> artifactShareRoute(
  BuildContext context, {
  required ValueListenable<ArtifactShareModel> model,
  required Widget Function(ArtifactShareModel model) panel,
}) {
  final title = raftText(context, 'Share');
  return raftFormRoute<void>(
    context,
    label: title,
    // Nothing on it is typed into, so there is nothing to discard.
    guardUnsaved: false,
    policy: RaftPresentationPolicy.contentSizedForm,
    dialogMaxWidth: 320,
    builder: (context) => RaftDialog.card(
      key: const ValueKey('artifact-share-panel'),
      title: title,
      onClose: () => Navigator.of(context).pop(),
      child: ValueListenableBuilder(
        valueListenable: model,
        builder: (context, value, _) => panel(value),
      ),
    ),
  );
}

enum _Copied { link, embed }

/// Web `SharePanelBody`: Who can open, then Copy link, Send to conversation,
/// Copy embed code, Share to other apps and Send as file, each where it is
/// offered.
class ArtifactSharePanel extends StatefulWidget {
  const ArtifactSharePanel({
    super.key,
    required this.data,
    required this.onCopyLink,
    required this.onSend,
    required this.onMove,
    required this.onCopyEmbed,
    required this.onShareLink,
    required this.onSendFile,
    this.serverName,
    this.originalConversationHome,
    this.embedOrigin,
    this.systemSharing = false,
  });

  final ArtifactViewerData data;
  final String? serverName;

  /// The conversation it can go back to, as a home of its own (Who can
  /// open's first choice where it lives wider now); null while this reader's
  /// lists don't have it.
  final ArtifactHome? originalConversationHome;

  /// The deployment's embed origin; null: no Copy embed code.
  final String? embedOrigin;

  /// The system share sheet is there (Android, iOS): Share to other apps and
  /// Send as file are offered (Web: a phone with `navigator.share`).
  final bool systemSharing;

  /// Copies the address; true once copied (the row says Copied).
  final Future<bool> Function() onCopyLink;
  final VoidCallback onSend;

  /// A home picked in Who can open (it moves, or asks first).
  final ValueChanged<ArtifactHomeTarget> onMove;

  /// Copies [code], or asks to turn link sharing on first and copies the code
  /// of what the server answered once it is on; true only when it was copied
  /// at once (the row says Copied).
  final Future<bool> Function(ArtifactEmbedOffer offer, String code)
  onCopyEmbed;
  final Future<void> Function() onShareLink;

  /// Reads [file] and hands it to the share sheet; [cancel] is cancelled when
  /// the panel goes.
  final Future<void> Function(ArtifactFile file, UploadCancellation cancel)
  onSendFile;

  @override
  State<ArtifactSharePanel> createState() => _ArtifactSharePanelState();
}

class _ArtifactSharePanelState extends State<ArtifactSharePanel> {
  /// Web `COPIED_FEEDBACK_MS`.
  static const _copiedFor = Duration(milliseconds: 1500);

  _Copied? copied;
  Timer? copiedTimer;

  /// The file being read for Send as file, or the link handed to the share
  /// sheet: one sheet at a time, so both rows wait meanwhile.
  UploadCancellation? sending;
  bool sharingLink = false;
  bool get sharing => sending != null || sharingLink;

  /// Copy embed code is asking to turn link sharing on: a second press
  /// (Enter again on the row) must not ask twice.
  bool embedding = false;

  @override
  void dispose() {
    copiedTimer?.cancel();
    sending?.cancel();
    super.dispose();
  }

  void flash(_Copied slot) {
    copiedTimer?.cancel();
    setState(() => copied = slot);
    copiedTimer = Timer(_copiedFor, () {
      if (mounted && copied == slot) setState(() => copied = null);
    });
  }

  Future<void> copyLink() async {
    if (await widget.onCopyLink() && mounted) flash(_Copied.link);
  }

  Future<void> copyEmbed(ArtifactEmbedOffer offer, String code) async {
    if (embedding) return;
    embedding = true;
    try {
      if (await widget.onCopyEmbed(offer, code) && mounted) {
        flash(_Copied.embed);
      }
    } finally {
      embedding = false;
    }
  }

  Future<void> shareLink() async {
    if (sharing) return;
    setState(() => sharingLink = true);
    try {
      await widget.onShareLink();
    } finally {
      if (mounted) setState(() => sharingLink = false);
    }
  }

  Future<void> sendFile(ArtifactFile file) async {
    if (sharing) return;
    final cancel = UploadCancellation();
    setState(() => sending = cancel);
    try {
      await widget.onSendFile(file, cancel);
    } finally {
      if (mounted && identical(sending, cancel)) setState(() => sending = null);
    }
  }

  void move(String kind) {
    final data = widget.data;
    if (kind == data.card.home.kind) return;
    final original = data.originalConversationId;
    widget.onMove(switch (kind) {
      'server' => const ArtifactHomeTarget.server(),
      'public' => const ArtifactHomeTarget.public(),
      _ when original != null => ArtifactHomeTarget.conversation(original),
      _ => throw StateError('No conversation to go back to.'),
    });
  }

  Widget who(BuildContext context) {
    String tr(String s) => raftText(context, s);
    final data = widget.data;
    final home = data.card.home;
    final scopes = artifactShareScopes(data);
    final audience = artifactAudience(context, home, widget.serverName);
    if (scopes == null) {
      // Another server's reader is not told why: none of it is theirs.
      final reason = artifactReadsAsOutsider(data.card)
          ? null
          : tr(
              "Only a full server member who authored it, the agent's owner, "
              'or a server admin can change this.',
            );
      return RaftField(
        label: tr('Who can open'),
        hint: reason,
        hintBuilder: (context, style) => Text(
          reason!,
          key: const ValueKey('artifact-share-readonly-reason'),
          style: style,
        ),
        child: Row(
          key: const ValueKey('artifact-share-readonly-who'),
          spacing: RaftSpace.x2,
          children: [
            RaftIcon(artifactScopeGlyph(home), size: 16),
            Expanded(
              child: Text(
                raftFormat(context, '{audience} can open', {
                  'audience': audience,
                }),
                style: RaftTokens.of(context)
                    .scale(RaftTypeScale.callout, weight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
    }
    final original = widget.originalConversationHome;
    String label(String kind) => switch (kind) {
      'server' => artifactScopeLabel(
        context,
        const ArtifactHome.server(),
        serverName: widget.serverName,
      ),
      'public' => tr('Anyone with the link'),
      _ when home.kind == 'conversation' => audience,
      _ when original != null => artifactAudience(
        context,
        original,
        widget.serverName,
      ),
      _ => tr('A conversation'),
    };
    return RaftField(
      label: tr('Who can open'),
      child: RaftSelectField<String>(
        key: const ValueKey('artifact-share-scope-select'),
        label: tr('Who can open'),
        chrome: RaftSelectRecipeChrome.field,
        value: home.kind,
        items: [
          for (final kind in scopes)
            RaftSelectItem(
              value: kind,
              label: label(kind),
              leading: RaftIcon(
                kind == home.kind
                    ? artifactScopeGlyph(home)
                    : switch (kind) {
                        'server' => RaftGlyph.users,
                        'public' => RaftGlyph.globe,
                        _ when original != null => artifactScopeGlyph(original),
                        _ => RaftGlyph.hash,
                      },
                size: 14,
              ),
              description: tr(switch (kind) {
                'server' => 'Members and agents of this server, not guests',
                'public' =>
                  'No sign-in needed. Latest version only, without comments',
                _ => 'Only people and agents in that conversation',
              }),
            ),
        ],
        onChanged: (kind) {
          if (kind != null) move(kind);
        },
      ),
    );
  }

  Widget row(
    BuildContext context, {
    required String key,
    required RaftGlyph glyph,
    required String label,
    VoidCallback? onPressed,
    bool disabled = false,
  }) => RaftListRow(
    key: ValueKey(key),
    variant: RaftListRowVariant.entry,
    disabled: disabled,
    onPressed: disabled ? null : onPressed,
    children: [
      RaftListRowIcon(glyph),
      RaftListRowBody(
        children: [RaftListRowTitle(raftText(context, label), localize: false)],
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final card = data.card;
    final origin = widget.embedOrigin;
    final offer = artifactEmbedOffer(origin, data);
    final code = offer == null
        ? null
        : artifactEmbedCode(origin!, card.id, card.title);
    final file = widget.systemSharing ? artifactShareTarget(data) : null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x2,
      children: [
        who(context),
        const RaftSeparator(),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            row(
              context,
              key: 'artifact-share-copy-link',
              glyph: copied == _Copied.link ? RaftGlyph.check : RaftGlyph.link,
              label: copied == _Copied.link ? 'Copied' : 'Copy link',
              onPressed: () => unawaited(copyLink()),
            ),
            // Web leaves Send out for another server's reader, whose header
            // has Fork in Raft (the same dialog) instead. This app has no
            // Fork in Raft, so Send stays for them too.
            row(
              context,
              key: 'artifact-share-send',
              glyph: RaftGlyph.forward,
              label: 'Send to conversation',
              onPressed: widget.onSend,
            ),
            if (offer != null && code != null)
              row(
                context,
                key: 'artifact-share-embed',
                glyph: copied == _Copied.embed
                    ? RaftGlyph.check
                    : RaftGlyph.code,
                label: copied == _Copied.embed ? 'Copied' : 'Copy embed code',
                onPressed: () => unawaited(copyEmbed(offer, code)),
              ),
            if (widget.systemSharing)
              row(
                context,
                key: 'artifact-share-other-apps',
                glyph: RaftGlyph.share,
                label: 'Share to other apps',
                disabled: sharing,
                onPressed: () => unawaited(shareLink()),
              ),
            if (file != null)
              row(
                context,
                key: 'artifact-share-send-file',
                glyph: RaftGlyph.fileUp,
                label: 'Send as file',
                disabled: sharing,
                onPressed: () => unawaited(sendFile(file)),
              ),
          ],
        ),
      ],
    );
  }
}
