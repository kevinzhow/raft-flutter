import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/artifacts/artifact_link_labels.dart';

/// W45-11-06: the rules that turn the links route's answer into Porthole link labels (Web v1.45
/// artifactLinkLabels.ts): Porthole's limits, its tag characters, and the route's shape.
void main() {
  const roadmap = 'https://app.raft.build/artifacts/AAAAAAAAAAAAAAAAAAAAAA';
  const deleted = 'https://app.raft.build/artifacts/BBBBBBBBBBBBBBBBBBBBBB';
  Map<String, Object?> link(String href, Map<String, Object?> target) => {
    'href': href,
    'path': 'probe.html',
    'bare': true,
    'id': 'pt_00000000-0000-4000-8000-000000000001',
    'version': null,
    'target': target,
    'authorSees': true,
  };

  group('artifactLinkLabels', () {
    const words = (deleted: 'Deleted', unavailable: 'No access to this');
    ArtifactContentLink ok(
      String title, {
      String kind = 'html',
      int? version,
    }) => ArtifactContentLink(
      href: roadmap,
      bare: true,
      version: version,
      target: ArtifactLinkOk(title: title, kind: kind),
      authorSees: true,
    );

    test('a long title is cut to Porthole\'s 300 characters with its suffix, '
        'never through a surrogate pair', () {
      final plain = artifactLinkLabel(ok('a' * 400, version: 3), words)!.text;
      expect(plain.length, 300);
      expect(plain, endsWith('a… · v3'));
      // A pair whose high half would be the last character kept is dropped whole.
      final title = '${'a' * 293}😀${'b' * 20}';
      final emoji = artifactLinkLabel(ok(title, version: 3), words)!.text;
      expect(emoji, '${'a' * 293}… · v3');
      expect(artifactLinkLabel(ok('a' * 300), words)!.text, 'a' * 300);
    });

    test('a tag is held to Porthole\'s characters', () {
      expect(artifactLinkTag('Mark Down!'), 'artifact-markdown');
      expect(artifactLinkTag('???'), 'artifact-other');
      expect(artifactLinkTag('x' * 40), 'artifact-${'x' * 23}');
    });

    test('a blank title labels nothing; at most 500 labels', () {
      expect(artifactLinkLabel(ok('   '), words), isNull);
      final many = [
        for (var i = 0; i < 600; i++)
          ArtifactContentLink(
            href: '$roadmap?$i',
            bare: true,
            version: null,
            target: const ArtifactLinkDeleted(),
            authorSees: true,
          ),
      ];
      expect(artifactLinkLabels(many, words), hasLength(500));
    });

    test('an answer not of the route\'s shape is no links; a malformed link '
        'is left out', () {
      expect(ArtifactContentLinks.parse({'version': 1}), isNull);
      expect(ArtifactContentLinks.parse({'links': []}), isNull);
      final parsed = ArtifactContentLinks.parse({
        'version': 1,
        'links': [
          link(roadmap, {'state': 'ok', 'title': 'Roadmap', 'kind': 'html'}),
          link(deleted, {'state': 'gone'}),
          {'href': 7},
        ],
      })!;
      expect(parsed.links.map((each) => each.href), [roadmap]);
    });
  });
}
