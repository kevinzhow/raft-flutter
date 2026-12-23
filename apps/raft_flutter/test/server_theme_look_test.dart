import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart' show RaftRecord;
import 'package:raft_flutter/data/server_theme_look.dart';
import 'package:raft_ui/raft_ui.dart';

void main() {
  test(
    'a server record without theme carries no look (Raft Yellow paints)',
    () {
      expect(serverThemeLook(null), isNull);
      expect(
        serverThemeLook(RaftRecord({'id': 's1', 'name': 'Alpha'})),
        isNull,
      );
      expect(
        appearanceForServer(
          const RaftAppearance(),
          RaftRecord({'id': 's1'}),
        ).themeId,
        'raft',
      );
    },
  );

  test('the record look is the theme and decor, decor on unless false', () {
    final bots = serverThemeLook(
      RaftRecord({'id': 's1', 'theme': 'bots', 'plan': 'pro'}),
    );
    expect(bots, const ServerThemeLook(themeId: 'bots', decor: true));
    expect(
      serverThemeLook(
        RaftRecord({'id': 's1', 'theme': 'bots', 'themeDecor': false}),
      )!.decor,
      isFalse,
    );
    // An unknown theme id reads as the foundation.
    expect(
      serverThemeLook(RaftRecord({'id': 's1', 'theme': 'future-look'}))!
          .themeId,
      'raft',
    );
    expect(
      serverThemeLook(RaftRecord({'id': 's1', 'theme': null}))!.themeId,
      'raft',
    );
  });

  test(
    'a Pro theme shows as Raft on a Free server (Web effectiveRaftTheme)',
    () {
      // Free: plan missing, empty or "free".
      for (final plan in [null, '', 'free']) {
        final record = RaftRecord({
          'id': 's1',
          'theme': 'boring',
          'plan': ?plan,
        });
        expect(serverThemeLook(record)!.themeId, 'raft', reason: '$plan');
      }
      expect(
        serverThemeLook(
          RaftRecord({'id': 's1', 'theme': 'boring', 'plan': 'pro'}),
        )!.themeId,
        'boring',
      );
      expect(
        serverThemeLook(
          RaftRecord({'id': 's1', 'theme': 'boring'}),
          plan: 'business',
        )!.themeId,
        'boring',
      );
      // A basic theme is never gated.
      expect(
        serverThemeLook(
          RaftRecord({'id': 's1', 'theme': 'space', 'plan': 'free'}),
        )!.themeId,
        'space',
      );
    },
  );

  test('appearanceForServer keeps the device mode, sets the theme pack', () {
    final base = const RaftAppearance(mode: ThemeMode.dark);
    final bots = appearanceForServer(
      base,
      RaftRecord({'id': 's1', 'theme': 'bots', 'plan': 'pro'}),
    );
    expect(bots.mode, ThemeMode.dark);
    expect(bots.themeId, 'bots');
    expect(bots.pack.id, 'bots');
    final boringFree = appearanceForServer(
      base,
      RaftRecord({'id': 's1', 'theme': 'boring', 'plan': 'free'}),
    );
    expect(boringFree.themeId, 'raft');
    expect(boringFree.pack.id, 'raft');
    // Unknown pack ids paint Raft (packForThemeId).
    expect(const RaftAppearance(themeId: 'nope').pack.id, 'raft');
    expect(const RaftAppearance(themeId: 'spooky').pack.id, 'spooky');
    expect(base.copyWith(themeId: 'bots').mode, ThemeMode.dark);
  });
}
