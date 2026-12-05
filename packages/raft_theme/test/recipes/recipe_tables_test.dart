// The generated recipe layer is two tables: the Tailwind utility table, and
// the class list of every slot of every variant combination of every recipe.
// tool/recipes/gen_dart.mjs derives the committed checksums from
// build/recipes/recipes.json, never from the Dart it emits, so they pin the
// data independently of how that Dart is spelled: packing the tables more
// tightly must leave this test green, and a wrong index, a mis-shared literal,
// a moved axis default or a dropped variant turns it red.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_theme/recipes.dart';

/// 64-bit FNV-1a, mirrored by `fnv1a64()` in tool/recipes/gen_dart.mjs.
///
/// Dart ints are 64-bit on every target this package is tested on, so the
/// multiply wraps exactly like the BigInt the generator masks to 64 bits.
String _checksum(String text) {
  var hash = 0xcbf29ce484222325;
  for (final byte in utf8.encode(text)) {
    hash = (hash ^ byte) * 0x100000001b3;
  }
  return ((hash >>> 32).toRadixString(16).padLeft(8, '0')) +
      ((hash & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0'));
}

// Flutter's test engine does not implement Isolate package-URI resolution, and
// the project gates run `flutter test` from apps/raft_flutter, so a path
// relative to the test process's cwd silently finds nothing. Follow this
// workspace's actual package_config instead, as steps_css_parity_test does.
File _fixture() {
  var directory = Directory.current.absolute;
  while (true) {
    final configFile = File.fromUri(
      directory.uri.resolve('.dart_tool/package_config.json'),
    );
    if (configFile.existsSync()) {
      final config = jsonDecode(configFile.readAsStringSync()) as Map;
      final package = (config['packages'] as List).cast<Map>().singleWhere(
        (entry) => entry['name'] == 'raft_theme',
      );
      final packageRoot = Directory.fromUri(
        configFile.uri.resolve(package['rootUri'] as String),
      );
      return File.fromUri(
        packageRoot.uri.resolve('test/recipes/recipe_tables.g.json'),
      );
    }
    final parent = directory.parent;
    if (parent.path == directory.path) {
      throw StateError('Workspace package_config.json not found');
    }
    directory = parent;
  }
}

const _statusNames = {
  RaftUtilityStatus.resolved: 'resolved',
  RaftUtilityStatus.descendant: 'descendant',
  RaftUtilityStatus.marker: 'marker',
  RaftUtilityStatus.noCss: 'no-css',
};

String _utilityLine(RaftUtility u) => [
  u.name,
  u.order,
  _statusNames[u.status],
  u.layers
      .map(
        (l) => [
          l.target,
          l.atoms.join(','),
          l.specificity,
          l.decls
              .map(
                (d) =>
                    '${d.property}=${raftCssCanonical(d.value)}'
                    '${d.important ? '!' : ''}',
              )
              .join(';'),
        ].join('|'),
      )
      .join(' :: '),
].join('\t');

/// Every option of [axes] in mixed-radix order, first axis most significant;
/// an axis that allows unset reserves option 0 for the omitted prop.
Iterable<Map<String, String?>> _crossProduct(List<Map<String, dynamic>> axes) {
  Iterable<Map<String, String?>> walk(int depth, Map<String, String?> props) {
    if (depth == axes.length) return [props];
    final axis = axes[depth];
    final name = axis['name'] as String;
    final values = <String?>[
      if (axis['allowsUnset'] as bool) null,
      ...(axis['values'] as List).cast<String>(),
    ];
    return values.expand((value) => walk(depth + 1, {...props, name: value}));
  }

  return walk(0, const {});
}

/// The key the generator writes for [props]; a left-out axis reads empty.
String _key(List<Map<String, dynamic>> axes, Map<String, String?> props) => axes
    .map((axis) => '${axis['name']}=${props[axis['name']] ?? ''}')
    .join(';');

void main() {
  final file = _fixture();
  final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final recipes = (data['recipes'] as Map<String, dynamic>)
      .cast<String, dynamic>();

  test('the utility table carries the generated rows', () {
    final expected = data['utilities'] as Map<String, dynamic>;
    expect(raftRecipeUtilities.length, expected['count']);
    final rows = raftRecipeUtilities.map(_utilityLine).join('\n');
    expect(
      _checksum('$rows\n'),
      expected['rows'],
      reason:
          'raftRecipeUtilities no longer matches build/recipes/recipes.json; '
          'regenerate with tool/recipes/run',
    );
  });

  test('every published recipe is registered', () {
    expect(raftRecipes.keys.toSet(), recipes.keys.toSet());
  });

  // One case for all 165 recipes: the gate's per-file case budget is 60, and a
  // collected failure list names the recipe as precisely as a case name would.
  test('every recipe resolves every variant combination to its class list', () {
    final failures = <String>[];
    for (final entry in recipes.entries) {
      final expected = entry.value as Map<String, dynamic>;
      final axes = (expected['axes'] as List).cast<Map<String, dynamic>>();
      final slots = (expected['slots'] as List).cast<String>();
      final resolve = raftRecipes[entry.key]!;
      final lines = <String>[];
      void add(Map<String, String?> props) {
        final resolved = resolve(props);
        if (resolved.keys.join(',') != slots.join(',')) {
          failures.add('${entry.key}: slots ${resolved.keys} != $slots');
          return;
        }
        for (final slot in slots) {
          lines.add(
            '${_key(axes, props)}\t$slot\t${resolved[slot]!.classes.join(' ')}',
          );
        }
      }

      for (final props in _crossProduct(axes)) {
        add(props);
      }
      // Then one row per defaulted axis with that axis left out, so the axis
      // default is read rather than taken on trust.
      for (final defaulted in (expected['defaulted'] as List).cast<String>()) {
        add({
          for (final axis in axes)
            if (axis['name'] != defaulted)
              axis['name'] as String: (axis['values'] as List).first as String,
        });
      }
      final rows = expected['combinations'] as int;
      final defaults = (expected['defaulted'] as List).length;
      if (lines.length != (rows + defaults) * slots.length) {
        failures.add(
          '${entry.key}: ${lines.length} rows, want $rows + $defaults',
        );
        continue;
      }
      if (_checksum('${lines.join('\n')}\n') != expected['classes']) {
        failures.add(entry.key);
      }
    }
    expect(
      failures,
      isEmpty,
      reason:
          'these recipes no longer resolve to the generated class lists; '
          'regenerate with tool/recipes/run:\n${failures.join('\n')}',
    );
  });
}
