// zh_catalog_test only sees literals handed straight to raftText / raftFormat.
// The Computer page's Web v1.45 runtime install, runtime upgrade and revoked
// notice pass their copy through local helpers (`say`, `_spans`,
// `runtimeInstallUnsupportedSource`, icuText) and through widget props that
// draw it as given, so a missing Chinese entry there shows the user English.
// This scans every English sentence literal in those sources and requires a
// catalog entry for each.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart' show raftChinese;

/// Each is scanned whole: any UI sentence in them reaches the user.
const _sources = [
  'lib/features/computer_runtime_install.dart',
  'lib/features/computer_runtime_upgrade.dart',
  'lib/features/computer_revoked_notice.dart',
];

/// Literals that are not user-visible copy: ids, routes, fixture keys and the
/// enum-ish values the wire uses.
bool _isCopy(String text) {
  final value = text.trim();
  if (value.length < 4) return false;
  if (!value.contains(' ') && !value.contains('{')) return false;
  if (value.startsWith('/') || value.contains('://')) return false;
  if (value.startsWith('\$') || value.contains('\${')) return false;
  // A sentence starts with a capital, a digit placeholder or a quote.
  return RegExp(r'^[A-Z{"“]').hasMatch(value);
}

/// String literals in [source], single and double quoted, raw text only.
Iterable<String> _literals(String source) sync* {
  final pattern = RegExp(
    r"'((?:[^'\\\n]|\\.)*)'"
    r'|"((?:[^"\\\n]|\\.)*)"',
    multiLine: true,
  );
  for (final match in pattern.allMatches(source)) {
    final raw = match.group(1) ?? match.group(2) ?? '';
    yield raw
        .replaceAll(r"\'", "'")
        .replaceAll(r'\"', '"')
        .replaceAll(r'\$', r'$');
  }
}

void main() {
  test('every English sentence in the Computer runtime install, upgrade and revoked notice has a Chinese entry', () {
    final missing = <String>[];
    for (final path in _sources) {
      final file = File(path);
      expect(file.existsSync(), isTrue, reason: '$path is listed but missing');
      final source = file
          .readAsStringSync()
          // Comments explain the port; they are never shown.
          .replaceAll(RegExp(r'^\s*//.*$', multiLine: true), '');
      for (final literal in _literals(source)) {
        if (!_isCopy(literal)) continue;
        if (raftChinese.containsKey(literal)) continue;
        missing.add('$path: "$literal"');
      }
    }
    expect(
      missing,
      isEmpty,
      reason:
          'add these to packages/raft_ui/lib/src/l10n/zh_w45_d07d.dart '
          '(Web zh-cn wording where Web has the same English), then rerun '
          'python3 tool/gen_l10n_index.py',
    );
  });
}
