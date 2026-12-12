// Web EditChannelDialog and useActiveAttachmentUploads, v1.45.
import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/upload_failure.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/data/workspace_upload_route.dart';
import 'package:raft_flutter/features/channel_details_host.dart';
import 'package:raft_flutter/features/channel_settings.dart';

import 'support/joint_channel_fixture.dart' show fixture, host;

const _active = '/attachments/upload-sessions/c1/active';
const _upload = {
  'uploadId': 'u1',
  'filename': 'report.txt',
  'state': 'pending',
  'sizeBytes': 12,
};

RaftChannel _channel({String type = 'joint', String? job}) => RaftChannel({
  'id': 'c1',
  'name': 'work',
  'type': type,
  'joined': true,
  if (type == 'joint') 'channelCapabilities': {'federateChannels': true},
  if (job != null)
    'conversionJob': {'id': 'j1', 'phase': 'prepare', 'status': job},
});

Future<void> _open(
  WidgetTester t,
  WorkspaceController w,
  Map<String, FutureOr<dynamic> Function(RequestOptions)> routes,
  RaftChannel channel,
) async {
  addTearDown(w.dispose);
  w.channel = channel;
  w.channels = [channel];
  routes['POST /feature-flags/evaluate'] = (_) => {'evaluations': []};
  routes['GET /channels/c1/members'] = (_) => {'humans': [], 'agents': []};
  routes['GET /servers/s1/sidebar-order'] = (_) => {};
  routes['GET /channels/c1/notification-settings'] = (_) => {
    'activityMuted': false,
  };
  routes['GET /channels/c1/message-display-settings'] = (_) => {
    'collapseLongMessages': false,
  };
  routes['GET $_active'] = (_) => {
    'uploads': [_upload],
  };
  final store = ChannelDetailsStore.of(w)..open(channel);
  await t.pumpWidget(
    host(
      ListenableBuilder(
        listenable: store,
        builder: (context, _) => ChannelDetailsHost(controller: w),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('member can cancel their own upload during conversion', (
    t,
  ) async {
    final (w, api) = (await t.runAsync(() => fixture('member')))!;
    await _open(t, w, api.routes, _channel(type: 'private', job: 'running'));
    expect(w.can('federateChannels'), isFalse);
    expect(find.text('report.txt'), findsOneWidget);
    var deletes = 0;
    api.routes['DELETE /attachments/upload-sessions/u1'] = (o) {
      deletes++;
      return {};
    };
    await t.ensureVisible(find.text('Cancel Upload'));
    await t.tap(find.text('Cancel Upload'));
    await t.pumpAndSettle();
    await t.tap(find.text('Cancel Upload').last);
    await t.pumpAndSettle();
    expect(deletes, 1);
    // The follow-up read still includes the upload while deletion settles.
    expect(find.text('report.txt'), findsNothing);
    expect(api.calls.where((call) => call.path == _active), hasLength(2));
    expect(find.text('Cancel connecting'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Return to Channel closes Details without selecting again', (
    t,
  ) async {
    final (w, api) = (await t.runAsync(() => fixture('owner')))!;
    await _open(t, w, api.routes, _channel());
    await t.ensureVisible(find.text('Return to Channel'));
    await t.tap(find.text('Return to Channel'));
    await t.pumpAndSettle();
    expect(find.byType(ChannelSettings), findsNothing);
    expect(w.selected, isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('composer finishing a session removes its row in open Settings', (
    t,
  ) async {
    final (w, api) = (await t.runAsync(() => fixture('owner')))!;
    await _open(t, w, api.routes, _channel());
    expect(find.text('report.txt'), findsOneWidget);
    api.routes['GET /attachments/upload-capabilities'] = (_) => {
      'directUploadEnabled': true,
      'directUploadThresholdBytes': 4,
      'maxBytes': 1024,
    };
    api.routes['GET /attachments/upload-sessions/u1'] = (_) => {
      'state': 'completed',
      'attachment': {'id': 'a1'},
    };
    api.routes['GET $_active'] = (_) => {'uploads': []};
    final other = UploadDraft('other.txt', Uint8List(12), key: 2);
    directUploadOf(other).uploadId = 'u2';
    api.routes['GET /attachments/upload-sessions/u2'] = (_) => {
      'state': 'completed',
      'attachment': {'id': 'a2'},
    };
    await t.runAsync(() => uploadDraft(w.client, 'c2', other, (_, _) {}));
    await t.pumpAndSettle();
    expect(api.calls.where((call) => call.path == _active), hasLength(1));
    final draft = UploadDraft('report.txt', Uint8List(12), key: 1);
    directUploadOf(draft).uploadId = 'u1';
    await t.runAsync(() => uploadDraft(w.client, 'c1', draft, (_, _) {}));
    await t.pumpAndSettle();
    expect(find.text('report.txt'), findsNothing);
    expect(api.calls.where((call) => call.path == _active), hasLength(2));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('settled private channel does not request active uploads', (
    t,
  ) async {
    final (w, api) = (await t.runAsync(() => fixture('owner')))!;
    await _open(t, w, api.routes, _channel(type: 'private', job: 'canceled'));
    expect(find.text('report.txt'), findsNothing);
    expect(api.calls.where((call) => call.path == _active), isEmpty);
    await t.pumpWidget(const SizedBox());
  });
}
