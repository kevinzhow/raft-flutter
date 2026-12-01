import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:markdown/markdown.dart' as md;

import 'localization.dart';
import 'markdown_autolink.dart';

@immutable
class RaftMessageSemanticsAction {
  const RaftMessageSemanticsAction(this.label, this.onInvoke);

  final String label;

  final void Function(BuildContext row) onInvoke;
}

class RaftMessageSemanticsScope extends InheritedWidget {
  const RaftMessageSemanticsScope({
    super.key,
    required this.visibleFraction,
    required super.child,
  });

  final ValueNotifier<double?> visibleFraction;

  static RaftMessageSemanticsScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RaftMessageSemanticsScope>();

  @override
  bool updateShouldNotify(RaftMessageSemanticsScope oldWidget) =>
      !identical(visibleFraction, oldWidget.visibleFraction);
}

String raftMessageSemanticsExcerpt(String text, double? visibleFraction) {
  if (visibleFraction == null || visibleFraction >= 1) return text;
  final budget = (text.length * visibleFraction.clamp(0.0, 1.0)).floor();
  if (budget >= text.length) return text;
  var cut = budget;
  final boundary = RegExp(r'[\s，。！？、；：,.!?;:]');
  for (var i = budget; i > budget * .7 && i > 0; i--) {
    if (boundary.hasMatch(text[i - 1])) {
      cut = i;
      break;
    }
  }
  return '${text.substring(0, cut).trimRight()}…';
}

final _textCache = LinkedHashMap<(String, String), String>();
final _fence = RegExp(r'^ {0,3}(`{3,}|~{3,})\s*([^\s`]*)\s*$');

String raftCodeBlockSemanticsLabel(
  BuildContext context,
  String code,
  String? language,
) {
  final lines = code.isEmpty ? 0 : '\n'.allMatches(code).length + 1;
  final lang = language == null || language.isEmpty ? null : language;
  return lang == null
      ? raftFormat(
          context,
          lines == 1 ? 'Code block, {lines} line' : 'Code block, {lines} lines',
          {'lines': lines},
        )
      : raftFormat(
          context,
          lines == 1
              ? 'Code block, {lines} line, {language}'
              : 'Code block, {lines} lines, {language}',
          {'lines': lines, 'language': lang},
        );
}

String raftMessageSemanticsText(BuildContext context, String markdown) {
  final locale = Localizations.maybeLocaleOf(context)?.languageCode ?? '';
  final key = (locale, markdown);
  final cached = _textCache.remove(key);
  if (cached != null) return _textCache[key] = cached;
  final out = <String>[];
  final prose = StringBuffer();
  void flush() {
    if (prose.isEmpty) return;
    out.addAll(_plainLines(prose.toString()));
    prose.clear();
  }

  final lines = markdown.split('\n');
  for (var i = 0; i < lines.length; i++) {
    final start = _fence.firstMatch(lines[i]);
    if (start == null) {
      prose.writeln(lines[i]);
      continue;
    }
    final fence = start[1]!;
    var end = i + 1;
    final close = RegExp(
      '^ {0,3}${RegExp.escape(fence[0])}{${fence.length},}\\s*\$',
    );
    while (end < lines.length && !close.hasMatch(lines[end])) {
      end++;
    }
    if (end == lines.length) {
      prose.writeln(lines[i]);
      continue;
    }
    flush();
    final language = start[2]!;
    out.add(
      language.toLowerCase() == 'mermaid'
          ? raftText(context, 'Mermaid diagram')
          : raftCodeBlockSemanticsLabel(
              context,
              lines.sublist(i + 1, end).join('\n'),
              language,
            ),
    );
    i = end;
  }
  flush();
  final text = out.join('\n');
  _textCache[key] = text;
  if (_textCache.length > 512) _textCache.remove(_textCache.keys.first);
  return text;
}

final _codeSpan = RegExp(r'(`+)(.+?)\1');
final _image = RegExp(r'!\[((?:\\.|[^\]\\])*)\]\([^)]*\)');
final _authoredLink = RegExp(
  r'\[((?:\\.|[^\]\\])*)\]\(\s*<?([^)\s>]*)>?(?:\s+"[^"]*")?\s*\)',
);
final _angleLink = RegExp(r'<((?:https?|mailto):[^>\s]+)>');
final _urlHint = RegExp(r'://|www\.', caseSensitive: false);
final _sentinel = RegExp(
  '\u{E000}([^\u{E001}]*)\u{E001}([^\u{E002}]*)\u{E002}',
);
final _escape = RegExp(r'\\([\\`*_{}\[\]()#+\-.!|~<>])');
final _emphasis = RegExp(
  r'\*\*|__|~~|(?<![\w*\\])[*_](?=\S)|(?<=\S)[*_](?![\w*])',
);
final _blockPrefix = RegExp(
  r'^\s{0,3}(?:#{1,6}\s+|(?:>\s?)+|(?:[-*+]|\d+[.)])\s+(?:\[[ xX]\]\s+)?)+',
);
final _rule = RegExp(r'^\s{0,3}(?:(?:[-*_]\s*){3,}|\|?[\s:|-]*-[\s:|-]*)$');

String _unescape(String text) => text.replaceAllMapped(_escape, (m) => m[1]!);

List<String> _plainLines(String markdown) {
  final lines = <String>[];
  for (final raw in markdown.split('\n')) {
    if (raw.trim().isEmpty || _rule.hasMatch(raw)) continue;
    var line = raw.replaceFirst(_blockPrefix, '');
    line = line
        .replaceAllMapped(_codeSpan, (m) => m[2]!)
        .replaceAllMapped(_sentinel, (m) => m[2]!)
        .replaceAllMapped(_image, (m) => m[1]!)
        .replaceAllMapped(_authoredLink, (m) => m[1]!)
        .replaceAllMapped(_angleLink, (m) => m[1]!)
        .replaceAll(_emphasis, '')
        .replaceAll('|', ' ');
    line = _unescape(line).replaceAll(RegExp(r'\s+'), ' ').trim();
    if (line.isNotEmpty) lines.add(line);
  }
  return lines;
}

List<RaftMessageSemanticsLink> raftTreeSemanticsLinks(List<md.Node> nodes) {
  final found = <RaftMessageSemanticsLink>[];
  void visit(md.Node node) {
    if (node is! md.Element) return;
    final href = node.attributes['href'];
    if (node.tag == 'a' && href != null) {
      final label = node.textContent.trim();
      found.add((label: label.isEmpty ? href : label, href: href));
      return;
    }
    for (final child in node.children ?? const <md.Node>[]) {
      visit(child);
    }
  }

  nodes.forEach(visit);
  return found;
}

typedef RaftMessageSemanticsLink = ({String label, String href});

final _linkCache = LinkedHashMap<String, List<RaftMessageSemanticsLink>>();

List<RaftMessageSemanticsLink> raftMessageSemanticsLinks(String markdown) {
  final cached = _linkCache.remove(markdown);
  if (cached != null) return _linkCache[markdown] = cached;
  final found = <(int, RaftMessageSemanticsLink)>[];
  if (markdown.contains('](') ||
      _urlHint.hasMatch(markdown) ||
      markdown.contains('\u{E000}')) {
    final text = markdown.replaceAllMapped(
      _codeSpan,
      (m) => ' ' * m[0]!.length,
    );
    final taken = <(int, int)>[];
    bool free(Match m) => !taken.any((r) => m.start < r.$2 && r.$1 < m.end);
    for (final m in _image.allMatches(text)) {
      taken.add((m.start, m.end));
    }
    for (final m in _authoredLink.allMatches(text)) {
      if (m.start > 0 && text[m.start - 1] == '!') continue;
      taken.add((m.start, m.end));
      final label = _unescape(m[1]!.replaceAllMapped(_sentinel, (s) => s[2]!))
          .trim();
      found.add((m.start, (label: label.isEmpty ? m[2]! : label, href: m[2]!)));
      for (final s in _sentinel.allMatches(m[1]!)) {
        found.add((m.start + 1, (label: s[2]!, href: s[1]!)));
      }
    }
    for (final m in _sentinel.allMatches(text)) {
      if (!free(m)) continue;
      taken.add((m.start, m.end));
      found.add((m.start, (label: m[2]!, href: m[1]!)));
    }
    for (final m in _angleLink.allMatches(text)) {
      if (!free(m)) continue;
      taken.add((m.start, m.end));
      found.add((m.start, (label: m[1]!, href: m[1]!)));
    }
    for (final u in raftBareUrls(text)) {
      if (!taken.any((r) => u.start < r.$2 && r.$1 < u.end)) {
        found.add((u.start, (label: u.text, href: u.href)));
      }
    }
  }
  found.sort((a, b) => a.$1.compareTo(b.$1));
  final result = List<RaftMessageSemanticsLink>.unmodifiable([
    for (final (_, link) in found) link,
  ]);
  _linkCache[markdown] = result;
  if (_linkCache.length > 512) _linkCache.remove(_linkCache.keys.first);
  return result;
}

class RaftMessageProseSemantics extends StatelessWidget {
  const RaftMessageProseSemantics({
    super.key,
    required this.links,
    required this.onLink,
    required this.child,
  });
  final List<RaftMessageSemanticsLink> links;
  final ValueChanged<String>? onLink;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final prose = ExcludeSemantics(child: child);
    if (links.isEmpty) return prose;
    return Stack(
      children: [
        prose,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final link in links)
                Semantics(
                  container: true,
                  link: true,
                  label: link.label,
                  linkUrl: link.href.startsWith('http')
                      ? Uri.tryParse(link.href)
                      : null,
                  onTap: onLink == null ? null : () => onLink!(link.href),
                  // ignore: raft_lints/off_grid_spacing -- invisible semantics node, not layout
                  child: const SizedBox(height: 1),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class RaftMessageRowSemantics extends SingleChildRenderObjectWidget {
  const RaftMessageRowSemantics({
    super.key,
    required this.label,
    required this.actions,
    required this.onAction,
    this.onLongPress,
    super.child,
  });
  final String label;
  final List<String> actions;
  final ValueChanged<int> onAction;
  final VoidCallback? onLongPress;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMessageRowSemantics(
        label: label,
        actions: actions,
        onAction: onAction,
        onLongPress: onLongPress,
        textDirection: Directionality.of(context),
      );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderMessageRowSemantics renderObject,
  ) {
    renderObject.update(
      label: label,
      actions: actions,
      onAction: onAction,
      onLongPress: onLongPress,
      textDirection: Directionality.of(context),
    );
  }
}

class _RenderMessageRowSemantics extends RenderProxyBox {
  _RenderMessageRowSemantics({
    required this.label,
    required this.actions,
    required this.onAction,
    required this.onLongPress,
    required this.textDirection,
  });
  String label;
  List<String> actions;
  ValueChanged<int> onAction;
  VoidCallback? onLongPress;
  TextDirection textDirection;
  Map<CustomSemanticsAction, VoidCallback>? customActions;

  void update({
    required String label,
    required List<String> actions,
    required ValueChanged<int> onAction,
    required VoidCallback? onLongPress,
    required TextDirection textDirection,
  }) {
    this.onAction = onAction;
    final longPressChanged =
        (onLongPress == null) != (this.onLongPress == null);
    this.onLongPress = onLongPress;
    if (this.label == label &&
        listEquals(this.actions, actions) &&
        this.textDirection == textDirection &&
        !longPressChanged) {
      return;
    }
    this.label = label;
    if (!listEquals(this.actions, actions)) customActions = null;
    this.actions = actions;
    this.textDirection = textDirection;
    markNeedsSemanticsUpdate();
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..isSemanticBoundary = true
      ..explicitChildNodes = true
      ..label = label
      ..textDirection = textDirection
      ..customSemanticsActions = customActions ??= {
        for (var i = 0; i < actions.length; i++)
          CustomSemanticsAction(label: actions[i]): () => onAction(i),
      };
    if (onLongPress != null) config.onLongPress = () => onLongPress?.call();
  }
}
