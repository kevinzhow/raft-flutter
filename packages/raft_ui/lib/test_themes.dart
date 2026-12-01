library;

import 'dart:io';

import 'package:flutter/material.dart' show ThemeMode;

const raftModesVariable = 'RAFT_TEST_MODES';

Set<bool> selectModes(Map<String, String> env) {
  switch ((env[raftModesVariable] ?? '').trim().toLowerCase()) {
    case '' || 'all':
      return {false, true};
    case 'light':
      return {false};
    case 'dark':
      return {true};
    case final other:
      throw StateError(
        '$raftModesVariable must be light, dark or all, got $other.',
      );
  }
}

const raftTestTierVariable = 'RAFT_TEST_TIER';

bool get raftFullMatrix => Platform.environment[raftTestTierVariable] == 'full';

bool raftMatrixCell({required int theme, required int size}) =>
    matrixCellRuns(full: raftFullMatrix, theme: theme, size: size);

bool matrixCellRuns({
  required bool full,
  required int theme,
  required int size,
}) => full || theme == 0 || size == 0;

List<T> raftThemeMatrix<T>(
  List<T> variants, {
  bool full = false,
  bool Function(T variant)? dark,
}) => filterThemeVariants(
  variants,
  modes: full ? {false, true} : selectModes(Platform.environment),
  dark: dark,
);

List<T> filterThemeVariants<T>(
  List<T> variants, {
  required Set<bool> modes,
  bool Function(T variant)? dark,
}) {
  return [
    for (final variant in variants)
      if (_modeRuns(modes, dark == null ? _modeOf(variant) : dark(variant)))
        variant,
  ];
}

bool _modeRuns(Set<bool> modes, bool? dark) =>
    dark == null || modes.contains(dark);

bool? _modeOf(Object? variant) => switch (variant) {
  final bool dark => dark,
  ThemeMode.dark => true,
  ThemeMode.light => false,
  final String name when name.toLowerCase().contains('dark') => true,
  final String name when name.toLowerCase().contains('light') => false,
  _ => null,
};
