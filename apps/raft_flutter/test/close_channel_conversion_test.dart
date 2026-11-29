// The conversion strip's two surfaces: View's steps popover and the
// confirmation Cancel connecting asks for. New cases go in their own file
// because close_popups_test.dart is at its budget ceiling.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/channel_conversion_strip.dart';

import 'close_dialogs_test.dart' show anyX;
import 'close_popups_test.dart' show farPoint, mountHost, openWhile;
import 'support/close_registry_channel_conversion.dart';
import 'support/close_runner.dart';
import 'support/close_surface.dart';
import 'support/close_support.dart';

Widget _strip() => ChannelConversionStrip(
  channelName: 'launch-week',
  job: const {
    'id': 'j1',
    'status': 'running',
    'phase': 'move_parent_messages',
    'canCancel': true,
    'progress': <String, dynamic>{},
  },
  onCancel: () async {},
);

void main() {
  registerCloseTests(channelConversionSurfaces, {
    'channel-conversion-steps': (t, size) async {
      await mountHost(t, size, (_) => _strip());
      await t.tap(
        find.byKey(const ValueKey('channel-conversion-strip-view')),
      );
      await frames(t, 15);
      return SurfaceProbe(
        isOpen: openWhile(
          find.byKey(const ValueKey('channel-conversion-popover')),
        ),
        scrim: farPoint(size),
      );
    },
    'channel-conversion-cancel-confirm': (t, size) async {
      await mountHost(t, size, (_) => _strip());
      await t.tap(
        find.byKey(const ValueKey('channel-conversion-strip-view')),
      );
      await frames(t, 15);
      await t.tap(find.text('Cancel connecting'));
      await frames(t, 15);
      return SurfaceProbe(
        isOpen: openWhile(find.text('Cancel connecting?')),
        x: anyX,
      );
    },
  });
}
