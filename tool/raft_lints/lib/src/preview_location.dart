import 'package:analyzer/dart/ast/ast.dart';

import 'checks.dart';

/// Rule name (also the `// ignore: raft_lints/<name>` key).
const previewInLibRule = 'avoid_preview_in_lib';

/// Message texts, shared by the plugin rule and the command-line runner.
const previewInLibMessage =
    'Widget preview code under a shipped lib/: the client compiles it in. The '
    'previews live in the dev-only packages raft_previews (raft_ui components) '
    'and raft_app_previews (app features), which nothing the client depends on.';
const previewInLibCorrection =
    'Move the file to packages/raft_previews/lib/ui for a raft_ui component, or '
    'packages/raft_app_previews/lib for an app feature. `flutter widget-preview '
    'start` runs at the repo root and finds previews under the lib/ of every '
    'workspace package, so nothing has to ship to be previewable.';

/// The dev-only packages that hold the previews. Nothing the client ships
/// depends on them, so previews there cost the app nothing. They are two
/// because raft_ui dev-depends on raft_previews, which therefore may not reach
/// the app; raft_app_previews does, and only the app dev-depends on it.
const previewHostDirs = [
  'packages/raft_previews/lib/',
  'packages/raft_app_previews/lib/',
];

/// Libraries that only preview code uses.
const previewAnnotationLibrary = 'package:flutter/widget_previews.dart';
const previewPackagePrefixes = [
  'package:raft_previews/',
  'package:raft_app_previews/',
];

/// Product code whose name predates this rule: onboarding panes, no previews.
const _historicalNames = {'packages/raft_ui/lib/src/onboarding_previews.dart'};

/// The tokens only preview code uses; the command-line runner's pre-filter.
final _previewTokens = RegExp(
  r'widget_previews|raft(?:_app)?_previews|@(?:Multi)?Preview|\w*Previews\s*\(',
);

/// True when [source] can hold preview code at all (cheap textual test).
bool mayHavePreviewCode(String source) => _previewTokens.hasMatch(source);

String _posix(String path) => path.replaceAll('\\', '/');

/// A `lib/` file of the app or of a package, outside the preview packages.
bool isShippedLibFile(String path) {
  final file = _posix(path);
  if (previewHostDirs.any(file.contains)) return false;
  return RegExp(r'/(?:apps|packages)/[^/]+/lib/').hasMatch('/$file');
}

/// `previews.dart` or `<name>_previews.dart`: a preview catalog by name.
bool isPreviewCatalogName(String path) {
  final file = _posix(path);
  if (_historicalNames.any(file.endsWith)) return false;
  final name = file.split('/').last;
  return name == 'previews.dart' || name.endsWith('_previews.dart');
}

bool _isPreviewUri(String uri) =>
    uri == previewAnnotationLibrary ||
    previewPackagePrefixes.any(uri.startsWith);

bool _isPreviewAnnotation(Annotation node) {
  final name = node.name.name.split('.').last;
  return name == 'Preview' ||
      name == 'MultiPreview' ||
      (name.endsWith('Previews') && name != 'Previews');
}

/// Preview code in a shipped `lib/`: a preview catalog by name, an import or
/// export of the preview libraries, or a preview annotation. Reports once, at
/// the first offence, because the whole file belongs in a preview package.
void checkPreviewLocation(
  CompilationUnit unit,
  Report report, {
  required String path,
}) {
  if (!isShippedLibFile(path)) return;
  for (final directive in unit.directives) {
    final uri = switch (directive) {
      ImportDirective(:final uri) => uri.stringValue,
      ExportDirective(:final uri) => uri.stringValue,
      _ => null,
    };
    if (uri != null && _isPreviewUri(uri)) {
      report(previewInLibRule, directive);
      return;
    }
  }
  for (final declaration in unit.declarations) {
    for (final annotation in declaration.metadata) {
      if (_isPreviewAnnotation(annotation)) {
        report(previewInLibRule, annotation);
        return;
      }
    }
  }
  if (isPreviewCatalogName(path)) {
    report(previewInLibRule, unit.declarations.firstOrNull ?? unit);
  }
}
