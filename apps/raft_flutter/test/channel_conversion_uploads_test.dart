// The unfinished uploads of a channel being connected with people outside,
// in the channel settings: who sees them, and when a row goes away.
// Source: Web packages/web/src/components/channel/JointAttachmentUploadSection.tsx
// (its `useActiveAttachmentUploads` hook) at v1.33.1-source.1 (da842d091),
// mounted at features/channel/EditChannelDialog.tsx:754,1169.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/attachment_direct_upload.dart';
import 'package:raft_flutter/features/channel_conversion_uploads_section.dart';

import 'support/joint_channel_fixture.dart' show fixture, host;

Map<String, dynamic> channel({String type = 'joint'}) => {
  'id': 'c1',
  'name': 'work',
  'type': type,
  'joined': true,
};

Map<String, dynamic> upload(String id) => {
  'uploadId': id,
  'filename': '$id.png',
  'state': 'pending',
  'sizeBytes': 10,
};

Future<void> flush(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 30));
  }
}

void main() {
  testWidgets('an ordinary member sees the upload holding the conversion up', (
    t,
  ) async {
    // Web's gate is the channel alone, with no capability term: the person
    // whose own upload is blocking it is often a plain member, and they are
    // the only one who can cancel it.
    final (w, a) = (await t.runAsync(() => fixture('member')))!;
    addTearDown(w.dispose);
    w.channels = [RaftChannel(channel())];
    a.routes['GET /attachments/upload-sessions/c1/active'] = (_) => {
      'uploads': [upload('u1')],
    };
    expect(w.can('federateChannels'), isFalse);
    await t.pumpWidget(
      host(
        ChannelConversionUploadsSection(controller: w, channelId: 'c1'),
      ),
    );
    await flush(t);
    expect(find.text('u1.png'), findsOne);
    expect(find.text('Cancel upload'), findsOne);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a row goes when the composer finishes its upload', (t) async {
    final (w, a) = (await t.runAsync(fixture))!;
    addTearDown(w.dispose);
    w.channels = [RaftChannel(channel())];
    var active = [upload('u1')];
    a.routes['GET /attachments/upload-sessions/c1/active'] = (_) => {
      'uploads': active,
    };
    await t.pumpWidget(
      host(
        ChannelConversionUploadsSection(controller: w, channelId: 'c1'),
      ),
    );
    await flush(t);
    expect(find.text('u1.png'), findsOne);
    // The composer finished it: the server stops listing it, and the event is
    // what tells the settings to look again (Web
    // `subscribeAttachmentUploadChanged`).
    active = [];
    UploadSessionEvents.notify('u1', canceled: false);
    await flush(t);
    expect(
      find.text('u1.png'),
      findsNothing,
      reason: 'the settings must not keep offering Cancel upload for a '
          'session the server has already closed',
    );
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a regular channel with no conversion shows nothing', (t) async {
    final (w, a) = (await t.runAsync(fixture))!;
    addTearDown(w.dispose);
    w.channels = [RaftChannel(channel(type: 'channel'))];
    a.routes['GET /attachments/upload-sessions/c1/active'] = (_) => {
      'uploads': [upload('u1')],
    };
    await t.pumpWidget(
      host(
        ChannelConversionUploadsSection(controller: w, channelId: 'c1'),
      ),
    );
    await flush(t);
    expect(find.text('Uploads still in progress'), findsNothing);
    expect(
      a.calls.where((c) => c.path.contains('upload-sessions')),
      isEmpty,
      reason: 'nothing is read for a channel this cannot apply to',
    );
    await t.pumpWidget(const SizedBox());
  });
}
