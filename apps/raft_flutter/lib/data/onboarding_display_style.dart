// Web utils/onboardingDisplayStyle.ts (task #247): a new account picks its
// display style once, during onboarding. Kept on the device on purpose, like
// the appearance itself. Only account setup marks it pending, so people who
// signed up before this shipped are never asked; the picker (a setup step for
// owners, the same page for invited members) marks it done whatever they
// choose, including nothing.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:raft_ui/raft_ui.dart' show RaftAppearance;

import 'device_preferences.dart';
import 'plain_listenable.dart';

abstract final class OnboardingDisplayStyle {
  static const storageKey = 'raft:onboarding-display-style:v1';

  /// Notifies every gate when the choice becomes owed or is made.
  static final Listenable changes = _changes;
  static final _changes = PlainListenable();

  /// Set when "done" could not be stored, so Continue still closes the step
  /// for the rest of this run.
  static bool _doneThisSession = false;

  static String? _read() {
    if (_doneThisSession) return 'done';
    try {
      final value = DevicePreferences.current?.getString(storageKey);
      return value == 'pending' || value == 'done' ? value : null;
    } catch (_) {
      return null;
    }
  }

  static void _write(String value) {
    try {
      DevicePreferences.current?.setString(storageKey, value);
    } catch (_) {
      // Unavailable storage: the choice simply does not persist.
    }
    _changes.notify();
  }

  /// The display style step is owed on this device.
  static bool get pending => _read() == 'pending';

  /// Account setup. Never reopens a choice already made on this device.
  static void markPending() {
    if (_read() == null) _write('pending');
  }

  static void complete() {
    _doneThisSession = true;
    _write('done');
  }

  /// Tests: forget the in-memory "done".
  @visibleForTesting
  static void debugResetSession() => _doneThisSession = false;
}

/// AccountIdentitySetupPage: a new account sees light until it picks a style
/// later in onboarding. Only when the device has no appearance choice yet
/// (`raft.mode`); an existing one is the user's, and they are not asked.
void beginOnboardingDisplayStyle(
  RaftAppearance appearance,
  Future<void> Function(RaftAppearance) apply,
) {
  final preferences = DevicePreferences.current;
  if (preferences == null || preferences.containsKey('raft.mode')) return;
  // A brand-new account starts in light; onboarding offers the choice later.
  apply(appearance.copyWith(mode: ThemeMode.light));
  OnboardingDisplayStyle.markPending();
}
