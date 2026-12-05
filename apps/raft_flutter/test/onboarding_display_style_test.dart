// Web utils/onboardingDisplayStyle.ts and AccountIdentitySetupPage (task
// #247): only account setup asks for the display style, and only on a device
// with no appearance choice yet; once made, it is never asked again.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/onboarding_display_style.dart';
import 'package:raft_flutter/features/account_onboarding.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'parity/cases/screens/screen_fixture.dart';

void main() {
  Future<void> device(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    DevicePreferences.adopt(await SharedPreferences.getInstance());
    OnboardingDisplayStyle.debugResetSession();
  }

  tearDown(DevicePreferences.reset);

  group('the pending choice', () {
    test('is asked once and never reopened', () async {
      await device({});
      expect(OnboardingDisplayStyle.pending, isFalse);
      OnboardingDisplayStyle.markPending();
      expect(OnboardingDisplayStyle.pending, isTrue);
      expect(
        DevicePreferences.current!.getString(OnboardingDisplayStyle.storageKey),
        'pending',
      );
      OnboardingDisplayStyle.complete();
      expect(OnboardingDisplayStyle.pending, isFalse);
      OnboardingDisplayStyle.markPending();
      expect(OnboardingDisplayStyle.pending, isFalse);
    });

    test('done holds for the session when it cannot be stored', () async {
      DevicePreferences.reset();
      OnboardingDisplayStyle.debugResetSession();
      OnboardingDisplayStyle.complete();
      expect(OnboardingDisplayStyle.pending, isFalse);
    });

    test('reads what another window stored', () async {
      await device({OnboardingDisplayStyle.storageKey: 'pending'});
      expect(OnboardingDisplayStyle.pending, isTrue);
    });
  });

  group('account setup', () {
    Future<List<RaftAppearance>> open(
      WidgetTester t, {
      bool verified = true,
    }) async {
      final applied = <RaftAppearance>[];
      final client = ScreenFixtureClient(
        (method, path, query) => <String, dynamic>{},
        user: {
          'id': 'u',
          'email': 'ada@example.invalid',
          'emailVerified': verified,
        },
      );
      addTearDown(client.dispose);
      t.view
        ..physicalSize = const Size(900, 1400)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: AccountOnboardingView(
            client: client,
            onComplete: () async {},
            onSignOut: () async {},
            onIdentityStep: () => beginOnboardingDisplayStyle(
              const RaftAppearance(),
              (value) async => applied.add(value),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      return applied;
    }

    testWidgets('a new device starts light and owes the choice', (t) async {
      await device({});
      final applied = await open(t);
      expect(applied.map((a) => a.mode), [ThemeMode.light]);
      expect(OnboardingDisplayStyle.pending, isTrue);
    });

    testWidgets('a choice already on the device is left alone', (t) async {
      await device({'raft.mode': 'dark'});
      final applied = await open(t);
      expect(applied, isEmpty);
      expect(OnboardingDisplayStyle.pending, isFalse);
    });

    testWidgets('not while the email is unverified', (t) async {
      await device({});
      final applied = await open(t, verified: false);
      expect(applied, isEmpty);
      expect(OnboardingDisplayStyle.pending, isFalse);
    });
  });
}
