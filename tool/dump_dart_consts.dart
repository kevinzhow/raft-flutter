// Dumps the constant values a Dart library declares, as JSON, so a rewrite of a
// generated data file can be proved value-identical (run before and after, diff).
//
//   dart tool/dump_dart_consts.dart <library.dart> [Name | Class.member ...]
//
// Covers top-level consts and the static const fields and enum constants of
// every class and enum, private ones included (the library's parts too). With
// names, only those are printed. Values are evaluated by the analyzer's
// constant evaluator: ints and doubles are tagged so `12` and `12.0` differ,
// maps keep their order, instances list every field up the superclass chain.
import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/constant/value.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln(
      'usage: dart tool/dump_dart_consts.dart <library.dart> [names]',
    );
    exit(2);
  }
  final path = File(args.first).absolute.path;
  final session = AnalysisContextCollection(includedPaths: [path])
      .contextFor(path)
      .currentSession;
  final result = await session.getResolvedLibrary(path);
  if (result is! ResolvedLibraryResult) {
    stderr.writeln('cannot resolve $path: $result');
    exit(1);
  }
  final library = result.element;
  final values = <String, Object?>{};
  for (final v in library.topLevelVariables) {
    if (v.isConst) values[v.name!] = v.computeConstantValue();
  }
  for (final type in [...library.classes, ...library.enums]) {
    for (final f in type.fields) {
      if (f.isStatic && f.isConst)
        values['${type.name}.${f.name}'] = f.computeConstantValue();
    }
  }
  final wanted = args.skip(1).toSet();
  final out = {
    for (final e in values.entries)
      if (wanted.isEmpty ||
          wanted.contains(e.key) ||
          wanted.contains(e.key.split('.').first))
        e.key: _json(e.value as DartObject?, expand: true),
  };
  stdout.writeln(const JsonEncoder.withIndent(' ').convert(out));
}

/// Enum values print as `Type.name` except at the top ([expand]), where their fields show.
Object? _json(DartObject? o, {bool expand = false}) {
  if (o == null || o.isNull) return null;
  final type = o.type;
  if (!expand && type is InterfaceType && type.element is EnumElement) {
    return {
      'enum': '${type.element.name}.${o.getField('_name')!.toStringValue()}',
    };
  }
  if (o.toBoolValue() case final b?) return b;
  if (o.toIntValue() case final i?) return {'int': i};
  if (o.toDoubleValue() case final d?) return {'double': d.toString()};
  if (o.toStringValue() case final s?) return s;
  if (o.toListValue() case final l?) return [for (final e in l) _json(e)];
  if (o.toSetValue() case final s?)
    return {
      'set': [for (final e in s) _json(e)],
    };
  if (o.toMapValue() case final m?) {
    return {
      'map': [
        for (final e in m.entries) [_json(e.key), _json(e.value)],
      ],
    };
  }
  if (type is! InterfaceType) throw UnsupportedError('$type');
  final fields = <String, Object?>{};
  for (
    InterfaceType? t = type;
    t != null && !t.isDartCoreObject;
    t = t.superclass
  ) {
    for (final f in t.element.fields) {
      if (!f.isStatic && f.name != null && o.getField(f.name!) != null) {
        fields[f.name!] = _json(o.getField(f.name!));
      }
    }
  }
  return {'type': type.element.name, 'fields': fields};
}
