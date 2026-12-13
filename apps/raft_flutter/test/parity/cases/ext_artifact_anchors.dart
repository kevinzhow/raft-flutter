import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_session.dart';
import 'package:raft_flutter/features/artifacts/artifact_viewer_page.dart';

import '../parity_harness.dart';
import 'screens/screen_fixture.dart';

class _AnchorsClient extends ScreenFixtureClient {
  _AnchorsClient(super.route, {super.user, super.server})
    : super(origin: 'https://api.raft.build');

  @override
  bool get signedIn => true;

  @override
  Future<Uint8List> getBytes(String path) async {
    final response = await get('${Uri.parse(path).path}/content') as Map;
    return Uint8List.fromList(utf8.encode(response['content'] as String));
  }
}

Widget _anchorsViewer(ParityContext ctx) {
  final wire = ScreenWire(ctx.fixtureData);
  final fixture = ctx.fixtures['ext:artifact-anchors'] as Map;
  final routes = fixture['routes'] as Map;
  final server = RaftRecord(wire.server());
  final id = fixture['artifactId'] as String;
  final viewer = (routes['GET /artifacts/$id'] as Map)['viewer'] as Map;
  final client = _AnchorsClient(
    (method, path, query) =>
        routes['$method ${Uri.parse(path).path}'] ??
        wire.common(method, path, query),
    user: Map<String, dynamic>.from(viewer),
    server: server.id,
  );
  final workspace = WorkspaceController(client)..server = server;
  ctx.onDispose(() {
    workspace.dispose();
    client.dispose();
  });
  final clock = DateTime.parse(fixture['clockIso'] as String);
  return Scaffold(
    body: ArtifactWorkspaceViewer(
      session: ArtifactSession.of(workspace),
      target: ArtifactLinkTarget(id),
      page: ctx.props['platform'] == 'mobile',
      inCollection: true,
      onClose: () {},
      operatingSystem: 'linux',
      commentClock: () => clock,
    ),
  );
}

Future<void> _openList(WidgetTester tester, ParityContext ctx) async {
  await tester.pumpAndSettle();
  if (ctx.props['platform'] == 'mobile') {
    await tester.tap(
      find.byKey(const ValueKey('artifact-viewer-menu-trigger')).hitTestable(),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comments (11)').hitTestable());
  } else {
    await tester.tap(
      find.byKey(const ValueKey('artifact-comments-trigger')).hitTestable(),
    );
  }
  await tester.pumpAndSettle();
  expect(
    find.byKey(const ValueKey('artifact-comments-panel')).hitTestable(),
    findsOneWidget,
  );
}

final Map<String, ParityCase> extArtifactAnchorsCases = {
  for (final platform in ['desktop', 'phone'])
    for (final theme in ['light', 'dark'])
      'components.artifact-anchors.$platform.$theme': const ParityCase(
        widgets: ['ArtifactWorkspaceViewer', 'ArtifactCommentsPanel'],
        build: _anchorsViewer,
        interact: _openList,
      ),
};
