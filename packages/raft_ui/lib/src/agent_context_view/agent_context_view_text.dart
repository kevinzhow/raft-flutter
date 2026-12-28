import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' show Colors;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../agent_info_list.dart';
import '../avatar_content.dart';
import '../design_primitives.dart';
import '../icons.dart';
import '../interaction.dart';
import '../localization.dart';
import '../message_list_marker.dart';
import '../panel_layout.dart';
import '../raft/avatar.dart';
import '../raft/button.dart';
import '../raft/css_box.dart';
import '../raft/ui_tokens.dart';
import '../raft_selectable_paragraph.dart';
import '../raft_underline.dart';
import '../space.dart';
import '../theme.dart';
import '../tokens/tokens.dart';
import '../viewport_breakpoints.dart';
import 'agent_context_view_filter.dart';

/// Search pattern and active 0-based match index within one context part.
@immutable
final class AgentContextViewPartSearch {
  const AgentContextViewPartSearch({required this.pattern, required this.hit});

  final RegExp pattern;

  /// 0-based index of the current match inside this part, or null if elsewhere.
  final int? hit;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewPartSearch &&
      other.pattern.pattern == pattern.pattern &&
      other.pattern.isCaseSensitive == pattern.isCaseSensitive &&
      other.hit == hit;

  @override
  int get hashCode =>
      Object.hash(pattern.pattern, pattern.isCaseSensitive, hit);
}

/// Optional avatar builder for agents and humans across Agent Context View.
typedef AgentContextViewAvatarBuilder = Widget Function(
  BuildContext context, {
  required bool isAgent,
  required String name,
  String? id,
  String? avatarUrl,
  required RaftAvatarSize size,
  bool humanPlaceholder,
});

/// Formats an ISO-8601 timestamp for display.
typedef AgentContextViewTimeFormatter = String Function(String isoTime);

/// `--column-margin`: 16px on phone (< 768) or desktop fine pointer (>= 768),
/// 20px on tablet/touch >= 768 (raft-ui `styles.css`).
double agentContextViewColumnMargin(BuildContext context) {
  final width = raftBreakpointWidth(context);
  if (width < RaftScale.breakpoint['md']!) return RaftSpace.x4;
  return RaftInteraction.of(context).touch ? RaftSpace.x5 : RaftSpace.x4;
}

/// `--surface-inset`: 20px on touch/phone, 16px on desktop fine pointer >= 768.
double agentContextViewSurfaceInset(BuildContext context) {
  final width = raftBreakpointWidth(context);
  if (width >= RaftScale.breakpoint['md']! &&
      !RaftInteraction.of(context).touch) {
    return RaftSpace.x4;
  }
  return RaftSpace.x5;
}

/// Default avatar renderer backed by [RaftStickerAvatar] + [RaftAvatarContent].
Widget agentContextViewDefaultAvatar(
  BuildContext context, {
  required bool isAgent,
  required String name,
  String? id,
  String? avatarUrl,
  required RaftAvatarSize size,
  bool humanPlaceholder = false,
}) {
  if (!isAgent && humanPlaceholder) {
    return RaftStickerAvatar(
      size: size,
      type: RaftAvatarType.human,
      child: RaftAvatarPlaceholder(size: size),
    );
  }
  final String? pixelKey;
  final String? uploadedUrl;
  if (avatarUrl != null && avatarUrl.startsWith('pixel:')) {
    pixelKey = avatarUrl.substring('pixel:'.length);
    uploadedUrl = null;
  } else if (avatarUrl != null && avatarUrl.startsWith('pixel-human:')) {
    pixelKey = avatarUrl;
    uploadedUrl = null;
  } else {
    pixelKey = null;
    uploadedUrl = avatarUrl;
  }
  return RaftStickerAvatar(
    size: size,
    type: isAgent ? RaftAvatarType.agent : RaftAvatarType.human,
    child: RaftAvatarContent(
      name: name,
      kind: isAgent ? RaftAvatarContentKind.agent : RaftAvatarContentKind.human,
      uploadedUrl: uploadedUrl,
      pixelKey: pixelKey,
    ),
  );
}

/// Locale-aware integer formatting (matching `intl.formatNumber`).
String agentContextViewFormatNumber(BuildContext context, int value) {
  final locale = Localizations.maybeLocaleOf(context);
  final localeTag = locale == null
      ? 'en'
      : locale.countryCode != null && locale.countryCode!.isNotEmpty
      ? '${locale.languageCode}_${locale.countryCode}'
      : locale.languageCode;
  try {
    return NumberFormat.decimalPattern(localeTag).format(value);
  } catch (_) {
    return NumberFormat.decimalPattern('en').format(value);
  }
}

/// Locale-aware conjunction list formatting (matching `intl.formatList`).
String agentContextViewFormatList(BuildContext context, List<String> items) {
  if (items.isEmpty) return '';
  if (items.length == 1) return items.first;
  final lang = raftDisplayLanguageId(Localizations.maybeLocaleOf(context));
  if (lang == 'zh-cn' || lang == 'zh-tw') {
    if (items.length == 2) return '${items[0]}和${items[1]}';
    return '${items.sublist(0, items.length - 1).join('、')}和${items.last}';
  }
  if (lang == 'ja') return items.join('、');
  if (lang == 'ko') {
    return '${items.sublist(0, items.length - 1).join(', ')} 및 ${items.last}';
  }
  if (lang == 'es') {
    if (items.length == 2) return '${items[0]} y ${items[1]}';
    return '${items.sublist(0, items.length - 1).join(', ')} y ${items.last}';
  }
  if (lang == 'pt-br') {
    if (items.length == 2) return '${items[0]} e ${items[1]}';
    return '${items.sublist(0, items.length - 1).join(', ')} e ${items.last}';
  }
  if (lang == 'ru') {
    if (items.length == 2) return '${items[0]} и ${items[1]}';
    return '${items.sublist(0, items.length - 1).join(', ')} и ${items.last}';
  }
  if (items.length == 2) return '${items[0]} and ${items[1]}';
  return '${items.sublist(0, items.length - 1).join(', ')}, and ${items.last}';
}

String _pluralCategory(String lang, int n) {
  final abs = n.abs();
  switch (lang) {
    case 'zh-cn' || 'zh-tw' || 'ja' || 'ko':
      return 'other';
    case 'ru':
      final mod10 = abs % 10;
      final mod100 = abs % 100;
      if (mod10 == 1 && mod100 != 11) return 'one';
      if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
        return 'few';
      }
      return 'many';
    default:
      return abs == 1 ? 'one' : 'other';
  }
}

/// Formats an ICU message catalog entry with `{var, plural, ...}` clauses and
/// `{var}` placeholders across every supported display locale.
String agentContextViewFormatIcu(
  BuildContext context,
  String source,
  Map<String, Object?> values,
) {
  final template = raftText(context, source);
  final lang = raftDisplayLanguageId(Localizations.maybeLocaleOf(context));
  return _evalIcu(context, template, values, lang);
}

String _evalIcu(
  BuildContext context,
  String template,
  Map<String, Object?> values,
  String lang, {
  String? poundReplacement,
}) {
  final out = StringBuffer();
  var i = 0;
  while (i < template.length) {
    final ch = template.codeUnitAt(i);
    if (ch == 0x23 && poundReplacement != null) {
      // '#'
      out.write(poundReplacement);
      i++;
      continue;
    }
    if (ch != 0x7b) {
      // '{'
      out.writeCharCode(ch);
      i++;
      continue;
    }
    final close = _findMatchingBrace(template, i);
    if (close == -1) {
      out.writeCharCode(ch);
      i++;
      continue;
    }
    final inner = template.substring(i + 1, close);
    final comma = inner.indexOf(',');
    if (comma == -1) {
      final key = inner.trim();
      if (values.containsKey(key)) {
        out.write(values[key] ?? '');
      } else {
        out.write(template.substring(i, close + 1));
      }
    } else {
      final key = inner.substring(0, comma).trim();
      final rest = inner.substring(comma + 1).trimLeft();
      if (rest.startsWith('plural')) {
        final secondComma = rest.indexOf(',');
        final rawValue = values[key];
        final count = rawValue is num
            ? rawValue.toInt()
            : int.tryParse('$rawValue') ?? 0;
        final branches = secondComma == -1
            ? const <String, String>{}
            : _parsePluralBranches(rest.substring(secondComma + 1));
        final chosen =
            branches['=$count'] ??
            branches[_pluralCategory(lang, count)] ??
            branches['other'] ??
            '';
        final formattedCount = agentContextViewFormatNumber(context, count);
        out.write(
          _evalIcu(
            context,
            chosen,
            values,
            lang,
            poundReplacement: formattedCount,
          ),
        );
      } else {
        out.write(template.substring(i, close + 1));
      }
    }
    i = close + 1;
  }
  return out.toString();
}

int _findMatchingBrace(String text, int openIndex) {
  var depth = 0;
  for (var i = openIndex; i < text.length; i++) {
    final code = text.codeUnitAt(i);
    if (code == 0x7b) {
      depth++;
    } else if (code == 0x7d) {
      depth--;
      if (depth == 0) return i;
    }
  }
  return -1;
}

Map<String, String> _parsePluralBranches(String body) {
  final branches = <String, String>{};
  var i = 0;
  while (i < body.length) {
    while (i < body.length && body.codeUnitAt(i) <= 0x20) {
      i++;
    }
    if (i >= body.length) break;
    final keyStart = i;
    while (i < body.length &&
        body.codeUnitAt(i) > 0x20 &&
        body.codeUnitAt(i) != 0x7b) {
      i++;
    }
    final selector = body.substring(keyStart, i).trim();
    while (i < body.length && body.codeUnitAt(i) <= 0x20) {
      i++;
    }
    if (i >= body.length || body.codeUnitAt(i) != 0x7b) break;
    final close = _findMatchingBrace(body, i);
    if (close == -1) break;
    branches[selector] = body.substring(i + 1, close);
    i = close + 1;
  }
  return branches;
}

/// Formats byte sizes matching Web's `formatFileSizeBytes`.
String agentContextViewFormatFileSize(BuildContext context, int bytes) {
  if (bytes <= 0) return raftText(context, '0 B');
  if (bytes < 1024) {
    return raftFormat(context, '{value} B', {'value': bytes});
  }
  if (bytes < 1024 * 1024) {
    return raftFormat(context, '{value} KB', {
      'value': (bytes / 1024).toStringAsFixed(1),
    });
  }
  if (bytes < 1024 * 1024 * 1024) {
    return raftFormat(context, '{value} MB', {
      'value': (bytes / (1024 * 1024)).toStringAsFixed(1),
    });
  }
  return raftFormat(context, '{value} GB', {
    'value': (bytes / (1024 * 1024 * 1024)).toStringAsFixed(1),
  });
}

String _twoDigits(int n) => n < 10 ? '0$n' : '$n';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Default message-time formatter (`HH:mm`).
String agentContextViewDefaultFormatMessageTime(String isoTime) {
  final dt = DateTime.tryParse(isoTime)?.toLocal();
  if (dt == null) return isoTime;
  return '${_twoDigits(dt.hour)}:${_twoDigits(dt.minute)}';
}

/// Default medium date-time formatter (`Nov 5, 2026, 10:43`).
String agentContextViewDefaultFormatMediumDateTime(String isoTime) {
  final dt = DateTime.tryParse(isoTime)?.toLocal();
  if (dt == null) return isoTime;
  return '${_months[dt.month - 1]} ${dt.day}, ${dt.year}, '
      '${_twoDigits(dt.hour)}:${_twoDigits(dt.minute)}';
}

/// Default compact date formatter (`Oct 6, 2026`).
String agentContextViewDefaultFormatCompactDate(String isoTime) {
  final dt = DateTime.tryParse(isoTime)?.toLocal();
  if (dt == null) return isoTime;
  return '${_months[dt.month - 1]} ${dt.day}, ${dt.year}';
}

/// Default short date-time formatter (`Nov 5, 10:43`).
String agentContextViewDefaultFormatShortDateTime(String isoTime) {
  final dt = DateTime.tryParse(isoTime)?.toLocal();
  if (dt == null) return isoTime;
  return '${_months[dt.month - 1]} ${dt.day}, '
      '${_twoDigits(dt.hour)}:${_twoDigits(dt.minute)}';
}

/// Default runtime display name formatter.
String agentContextViewDefaultRuntimeDisplayName(String runtime) =>
    switch (runtime) {
      'claude' || 'claude-code' => 'Claude Code',
      'codex' => 'Codex',
      'kimi-sdk' => 'Kimi',
      'pi' => 'Pi',
      'builtin' => 'Built-in',
      'gemini' => 'Gemini CLI',
      'opencode' => 'OpenCode',
      _ => runtime,
    };

// ---------------------------------------------------------------------------
// Search hit highlighting (MessageItemSearchMatch)

String _identityShow(String text) => text;

/// Builds [InlineSpan]s for [pieces], painting search hits with `bg-you` +
/// `text-sticker-ink` + `rounded-sticker` and outlining the current hit with
/// a `2px` `foreground` ring (`AgentContextViewText.tsx`).
List<InlineSpan> agentContextViewBuildHighlightedSpans(
  BuildContext context,
  List<AgentContextViewTextPiece> pieces, {
  AgentContextViewPartSearch? search,
  TextStyle? baseStyle,
  String Function(String) show = _identityShow,
  GlobalKey? currentMatchKey,
  GestureRecognizer? recognizer,
  VoidCallback? onTap,
}) {
  final t = RaftTokens.of(context);
  final spans = <InlineSpan>[];
  for (final piece in pieces) {
    final text = show(piece.text);
    if (text.isEmpty) continue;
    if (piece.hit == null) {
      spans.add(TextSpan(text: text, style: baseStyle, recognizer: recognizer));
      continue;
    }
    final isCurrent = search?.hit != null && piece.hit == search!.hit;
    final lines = text.split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (i > 0) spans.add(const TextSpan(text: '\n'));
      final segment = lines[i];
      if (segment.isEmpty) continue;
      final markStyle = (baseStyle ?? const TextStyle()).copyWith(
        color: t.ui.stickerInk,
      );
      Widget markChild = Container(
        key: isCurrent && i == 0 ? currentMatchKey : null,
        // ds-allow: Web searchHit `px-[2px] py-px` (1px vertical keeps descenders inside mark)
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
        decoration: BoxDecoration(
          color: t.ui['you'],
          borderRadius: BorderRadius.circular(RaftRadius.sticker),
          border: isCurrent
              ? Border.all(color: t.ui.foreground, width: RaftSpace.half)
              : null,
        ),
        child: Text(segment, style: markStyle),
      );
      if (onTap != null) {
        markChild = MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: markChild,
          ),
        );
      }
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: markChild,
        ),
      );
    }
  }
  return spans;
}

/// Renders [text] with search hits highlighted.
class RaftAgentContextViewHighlightedText extends StatelessWidget {
  const RaftAgentContextViewHighlightedText({
    super.key,
    required this.text,
    this.search,
    this.style,
    this.show = _identityShow,
    this.currentMatchKey,
  });

  final String text;
  final AgentContextViewPartSearch? search;
  final TextStyle? style;
  final String Function(String) show;
  final GlobalKey? currentMatchKey;

  @override
  Widget build(BuildContext context) {
    final pattern = search?.pattern;
    if (pattern == null) {
      return Text(show(text), style: style);
    }
    final pieces = splitAgentContextViewHits(text, pattern);
    return Text.rich(
      TextSpan(
        style: style,
        children: agentContextViewBuildHighlightedSpans(
          context,
          pieces,
          search: search,
          baseStyle: style,
          show: show,
          currentMatchKey: currentMatchKey,
        ),
      ),
    );
  }
}

/// Renders a slice `[start, end)` of [text] while preserving whole-text match
/// numbering (`HighlightedSlice` in `AgentContextViewText.tsx`).
class RaftAgentContextViewHighlightedSlice extends StatelessWidget {
  const RaftAgentContextViewHighlightedSlice({
    super.key,
    required this.text,
    required this.start,
    required this.end,
    this.search,
    this.style,
    this.currentMatchKey,
  });

  final String text;
  final int start;
  final int end;
  final AgentContextViewPartSearch? search;
  final TextStyle? style;
  final GlobalKey? currentMatchKey;

  @override
  Widget build(BuildContext context) {
    final safeStart = start.clamp(0, text.length);
    final safeEnd = end.clamp(safeStart, text.length);
    final pattern = search?.pattern;
    if (pattern == null) {
      return Text(text.substring(safeStart, safeEnd), style: style);
    }
    final pieces = splitAgentContextViewSliceHits(
      text,
      safeStart,
      safeEnd,
      pattern,
    );
    return Text.rich(
      TextSpan(
        style: style,
        children: agentContextViewBuildHighlightedSpans(
          context,
          pieces,
          search: search,
          baseStyle: style,
          currentMatchKey: currentMatchKey,
        ),
      ),
    );
  }
}

/// Renders pre-sliced [AgentContextViewTextPiece]s (`HighlightedPieces`).
class RaftAgentContextViewHighlightedPieces extends StatelessWidget {
  const RaftAgentContextViewHighlightedPieces({
    super.key,
    required this.pieces,
    required this.search,
    this.style,
    this.currentMatchKey,
  });

  final List<AgentContextViewTextPiece> pieces;
  final AgentContextViewPartSearch? search;
  final TextStyle? style;
  final GlobalKey? currentMatchKey;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: style,
        children: agentContextViewBuildHighlightedSpans(
          context,
          pieces,
          search: search,
          baseStyle: style,
          currentMatchKey: currentMatchKey,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// CodeBlock & CopyIconButton (matching raft-ui `codeBlock` recipe)

/// Canonical `CodeBlock` frame for Agent Context View (`code-block.recipe.mjs`):
/// `rounded-container` (10px), `border border-line-hairline`, `bg-layer-code`,
/// optional 40px header (`h-10 border-b border-line-hairline pl-3 pr-2`), and
/// `px-3 py-2` body.
class RaftAgentContextViewCodeBlock extends StatelessWidget {
  const RaftAgentContextViewCodeBlock({
    super.key,
    this.header,
    this.title,
    this.actions,
    this.body,
    this.showHeaderBorder = true,
  });

  /// Optional custom header widget (e.g. interactive button header on [ToolResult]).
  final Widget? header;

  /// Title slot in the standard 40px header.
  final Widget? title;

  /// Optional trailing action widgets in the standard header.
  final List<Widget>? actions;

  /// Body content inside `px-3 py-2`.
  final Widget? body;

  /// Whether to paint the `border-b border-line-hairline` under the header.
  final bool showHeaderBorder;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final hairline = t.ui.lineHairline;
    final headerTextStyle = t.scale(
      RaftTypeScale.monoMeta,
      mono: true,
      color: t.ui.foregroundHint,
    );
    final bodyTextStyle = t.scale(
      RaftTypeScale.monoCode,
      mono: true,
      color: t.ui.foreground,
    );

    final Widget? resolvedHeader;
    if (header != null) {
      resolvedHeader = DecoratedBox(
        decoration: BoxDecoration(
          border: showHeaderBorder
              ? Border(
                  bottom: BorderSide(
                    color: hairline,
                    width: RaftSpace.hairline,
                  ),
                )
              : null,
        ),
        child: DefaultTextStyle.merge(style: headerTextStyle, child: header!),
      );
    } else if (title != null || (actions != null && actions!.isNotEmpty)) {
      resolvedHeader = Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.only(left: RaftSpace.x3, right: RaftSpace.x1),
        decoration: BoxDecoration(
          border: showHeaderBorder && body != null
              ? Border(
                  bottom: BorderSide(
                    color: hairline,
                    width: RaftSpace.hairline,
                  ),
                )
              : null,
        ),
        child: DefaultTextStyle.merge(
          style: headerTextStyle,
          child: Row(
            children: [
              if (title != null) Expanded(child: title!),
              if (actions != null && actions!.isNotEmpty) ...[
                const SizedBox(width: RaftSpace.x2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: RaftSpace.x1,
                  children: actions!,
                ),
              ],
            ],
          ),
        ),
      );
    } else {
      resolvedHeader = null;
    }

    return Container(
      decoration: raftSnapBorder(
        context,
        BoxDecoration(
          color: t.colors['layer-code'] ?? t.ui.fillMuted,
          borderRadius: BorderRadius.circular(
            t.size('radius.container', fallback: RaftRadius.container),
          ),
          border: Border.all(color: hairline, width: RaftSpace.hairline),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?resolvedHeader,
          if (body != null)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: RaftSpace.x3,
                vertical: RaftSpace.x2,
              ),
              child: DefaultTextStyle.merge(style: bodyTextStyle, child: body!),
            ),
        ],
      ),
    );
  }
}

/// Ghost icon button that copies [text] and flashes a checkmark for 2 seconds.
class RaftAgentContextViewCopyIconButton extends StatefulWidget {
  const RaftAgentContextViewCopyIconButton({
    super.key,
    required this.text,
    required this.copyLabel,
    required this.copiedLabel,
    this.onCopyText,
  });

  final String text;
  final String copyLabel;
  final String copiedLabel;
  final ValueChanged<String>? onCopyText;

  @override
  State<RaftAgentContextViewCopyIconButton> createState() =>
      _RaftAgentContextViewCopyIconButtonState();
}

class _RaftAgentContextViewCopyIconButtonState
    extends State<RaftAgentContextViewCopyIconButton> {
  bool _copied = false;
  Timer? _timer;

  @override
  void didUpdateWidget(RaftAgentContextViewCopyIconButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text && _copied) {
      _timer?.cancel();
      _copied = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _handleCopy() {
    if (widget.onCopyText != null) {
      widget.onCopyText!(widget.text);
    } else {
      unawaited(Clipboard.setData(ClipboardData(text: widget.text)));
    }
    _timer?.cancel();
    setState(() => _copied = true);
    _timer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final label = _copied ? widget.copiedLabel : widget.copyLabel;
    return RaftButton(
      label: '',
      glyph: _copied ? RaftGlyph.check : RaftGlyph.copy,
      glyphSize: 16,
      uiVariant: RaftButtonVariant.ghost,
      uiSize: RaftButtonSize.iconMd,
      tooltip: label,
      semanticLabel: label,
      onPressed: _handleCopy,
    );
  }
}

// ---------------------------------------------------------------------------
// FoldToggle, FoldedText, CodeCard, Hint

/// Quiet caption text link under folded text: `"Show all N lines"` / `"Show less"`.
class RaftAgentContextViewFoldToggle extends StatelessWidget {
  const RaftAgentContextViewFoldToggle({
    super.key,
    required this.open,
    required this.lines,
    required this.onToggle,
  });

  final bool open;
  final int lines;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final label = open
        ? raftText(context, 'Show less')
        : raftFormat(context, 'Show all {count} lines', {
            'count': agentContextViewFormatNumber(context, lines),
          });
    return Padding(
      padding: const EdgeInsets.only(top: RaftSpace.x1),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          expanded: open,
          child: RaftTextLink(
            key: const ValueKey('agent-context-view-fold'),
            label: label,
            variant: RaftTextLinkVariant.muted,
            scale: RaftTypeScale.caption,
            onPressed: onToggle,
          ),
        ),
      ),
    );
  }
}

/// Long text folded to its first lines, with [RaftAgentContextViewFoldToggle].
/// Supports `markdown`, `mono` (code), or plain text modes.
class RaftAgentContextViewFoldedText extends StatefulWidget {
  const RaftAgentContextViewFoldedText({
    super.key,
    required this.text,
    this.mono = false,
    this.markdown = false,
    this.whole = false,
    this.foldTo,
    this.open,
    this.onToggle,
    this.search,
    this.onOpenUrl,
    this.currentMatchKey,
  });

  final String text;
  final bool mono;
  final bool markdown;
  final bool whole;
  final int? foldTo;
  final bool? open;
  final VoidCallback? onToggle;
  final AgentContextViewPartSearch? search;
  final ValueChanged<String>? onOpenUrl;
  final GlobalKey? currentMatchKey;

  @override
  State<RaftAgentContextViewFoldedText> createState() =>
      _RaftAgentContextViewFoldedTextState();
}

class _RaftAgentContextViewFoldedTextState
    extends State<RaftAgentContextViewFoldedText> {
  bool _openState = false;

  bool get _open => widget.open ?? _openState;

  void _toggle() {
    if (widget.onToggle != null) {
      widget.onToggle!();
    } else {
      setState(() => _openState = !_openState);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final fold = agentContextViewFoldText(
      widget.text,
      whole: widget.whole,
      foldTo: widget.foldTo,
    );
    final shown = fold.long && !_open ? fold.folded : widget.text;
    final Widget body;
    if (widget.markdown) {
      body = RaftAgentContextViewMarkdown(
        source: shown,
        search: widget.search,
        onOpenUrl: widget.onOpenUrl,
        currentMatchKey: widget.currentMatchKey,
      );
    } else if (widget.mono) {
      body = RaftAgentContextViewHighlightedText(
        text: shown,
        search: widget.search,
        style: t.scale(
          RaftTypeScale.monoCode,
          mono: true,
          color: t.ui.foreground,
        ),
        currentMatchKey: widget.currentMatchKey,
      );
    } else {
      body = RaftAgentContextViewHighlightedText(
        text: shown,
        search: widget.search,
        style: t.scale(RaftTypeScale.callout, color: t.ui.foreground),
        currentMatchKey: widget.currentMatchKey,
      );
    }
    if (!fold.long) return body;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        body,
        RaftAgentContextViewFoldToggle(
          open: _open,
          lines: fold.lines,
          onToggle: _toggle,
        ),
      ],
    );
  }
}

/// Titled code card (`CodeCard` in `AgentContextViewText.tsx`).
class RaftAgentContextViewCodeCard extends StatelessWidget {
  const RaftAgentContextViewCodeCard({
    super.key,
    required this.title,
    required this.text,
    this.whole = false,
    this.open,
    this.onToggle,
    this.search,
    this.currentMatchKey,
  });

  final Widget title;
  final String text;
  final bool whole;
  final bool? open;
  final VoidCallback? onToggle;
  final AgentContextViewPartSearch? search;
  final GlobalKey? currentMatchKey;

  @override
  Widget build(BuildContext context) {
    return RaftAgentContextViewCodeBlock(
      title: title,
      body: RaftAgentContextViewFoldedText(
        text: text,
        mono: true,
        whole: whole,
        open: open,
        onToggle: onToggle,
        search: search,
        currentMatchKey: currentMatchKey,
      ),
    );
  }
}

/// Muted hint line with optional leading 16px glyph (`Hint` in `AgentContextViewText.tsx`).
class RaftAgentContextViewHint extends StatelessWidget {
  const RaftAgentContextViewHint({super.key, this.glyph, required this.text});

  final RaftGlyph? glyph;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style = t.scale(RaftTypeScale.callout, color: t.ui.foregroundMuted);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (glyph != null) ...[
          RaftIcon(glyph!, size: 16, color: t.ui.foregroundMuted),
          const SizedBox(width: RaftSpace.x1_5),
        ],
        Expanded(child: Text(text, style: style)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Safe Markdown subset renderer (`AgentContextViewMarkdown.tsx`)

String? _httpHostOf(String? href) {
  if (href == null) return null;
  final uri = Uri.tryParse(href);
  if (uri == null) return null;
  final scheme = uri.scheme.toLowerCase();
  if (scheme != 'http' && scheme != 'https') return null;
  return uri.host.isEmpty ? null : uri.host;
}

// Cached space-glyph metrics for inline code padding spans (avoids allocating
// a TextPainter per inline code span on every build).
final _inlineCodeMetricsCache =
    raftTextMetricsCache<
      (TextStyle, TextDirection, TextScaler),
      (LineMetrics, double)
    >();

(LineMetrics, double) _inlineCodeMetrics(
  TextStyle style,
  TextDirection direction,
  TextScaler scaler,
) => _inlineCodeMetricsCache.putIfAbsent((style, direction, scaler), () {
  final painter = TextPainter(
    text: TextSpan(text: ' ', style: style),
    textDirection: direction,
    textScaler: scaler,
  )..layout();
  final result = (painter.computeLineMetrics().single, painter.height);
  painter.dispose();
  return result;
});

final RegExp _whitespaceRe = RegExp(r'\s');

final _inlineCodeTokenWidthCache =
    raftTextMetricsCache<
      (String, TextStyle, TextDirection, TextScaler),
      double
    >();

double _inlineCodeTokenWidth(
  String token,
  TextStyle style,
  TextDirection direction,
  TextScaler scaler,
) => _inlineCodeTokenWidthCache.putIfAbsent(
  (token, style, direction, scaler),
  () {
    final painter = TextPainter(
      text: TextSpan(text: token, style: style),
      textDirection: direction,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  },
);

/// [RaftBackgroundSpan] subclass carrying the unbreakable leading token width
/// inputs so a paragraph's [LayoutBuilder] can apply CSS `overflow-wrap: break-word`
/// (moving an overflowing inline-code token onto a fresh line before breaking it
/// mid-word) without re-running search cursors, break budgets, or gesture recognizers.
final class _InlineCodeBackgroundSpan extends RaftBackgroundSpan {
  const _InlineCodeBackgroundSpan({
    required super.background,
    required super.radius,
    required super.verticalInset,
    required super.style,
    required super.children,
    required this.firstToken,
    required this.padWidth,
  });

  final String firstToken;
  final double padWidth;
}

List<InlineSpan> _applyInlineCodeLineBreaks(
  List<InlineSpan> spans,
  TextStyle baseStyle,
  double maxWidth,
  TextDirection direction,
  TextScaler scaler,
) {
  if (!maxWidth.isFinite) return spans;
  List<InlineSpan>? out;
  for (var i = 0; i < spans.length; i++) {
    final span = spans[i];
    if (span is _InlineCodeBackgroundSpan &&
        span.firstToken.isNotEmpty &&
        i > 0) {
      final tokenWidth =
          _inlineCodeTokenWidth(
            span.firstToken,
            span.style ?? baseStyle,
            direction,
            scaler,
          ) +
          span.padWidth;
      final prefix = out ?? spans.sublist(0, i);
      final overflowsLine =
          tokenWidth > maxWidth ||
          (_trailingLineWidth(prefix, baseStyle, maxWidth, direction, scaler) +
                  tokenWidth >
              maxWidth);
      if (overflowsLine) {
        out ??= spans.sublist(0, i);
        _breakBeforeOverflowingInlineCode(out, baseStyle);
        out.add(span);
        continue;
      }
    }
    out?.add(span);
  }
  return out ?? spans;
}

InlineSpan _stripWidgetSpans(InlineSpan span) {
  if (span is TextSpan) {
    final children = span.children;
    return TextSpan(
      text: span.text,
      style: span.style,
      children: children == null
          ? null
          : [for (final child in children) _stripWidgetSpans(child)],
    );
  }
  return const TextSpan(text: ' ');
}

double _trailingLineWidth(
  List<InlineSpan> prefix,
  TextStyle baseStyle,
  double maxWidth,
  TextDirection direction,
  TextScaler scaler,
) {
  if (!_hasTextOnCurrentLine(prefix)) return 0;
  final painter = TextPainter(
    text: TextSpan(
      style: baseStyle,
      children: [for (final span in prefix) _stripWidgetSpans(span)],
    ),
    textDirection: direction,
    textScaler: scaler,
  )..layout(maxWidth: maxWidth);
  final metrics = painter.computeLineMetrics();
  final width = metrics.isEmpty ? 0.0 : metrics.last.width;
  painter.dispose();
  return width;
}

bool _hasTextOnCurrentLine(List<InlineSpan> spans) {
  for (var i = spans.length - 1; i >= 0; i--) {
    final span = spans[i];
    if (span is TextSpan) {
      final text = span.text;
      if (text != null && text.isNotEmpty) {
        final nl = text.lastIndexOf('\n');
        if (nl >= 0) {
          return text.substring(nl + 1).trim().isNotEmpty;
        }
        if (text.trim().isNotEmpty) return true;
      }
      if (span.children != null && _hasTextOnCurrentLine(span.children!)) {
        return true;
      }
    } else if (span is WidgetSpan) {
      return true;
    }
  }
  return false;
}

void _breakBeforeOverflowingInlineCode(List<InlineSpan> out, TextStyle style) {
  if (!_hasTextOnCurrentLine(out)) return;
  final last = out.last;
  if (last is TextSpan &&
      last.children == null &&
      last.text != null &&
      last.text!.endsWith(' ')) {
    final trimmed = last.text!.substring(0, last.text!.length - 1);
    out[out.length - 1] = TextSpan(
      text: '$trimmed\n',
      style: last.style,
      recognizer: last.recognizer,
    );
    return;
  }
  out.add(TextSpan(text: '\n', style: style));
}

String _insertSoftBreaks(String text, AgentContextViewBreakBudget budget) {
  if (!text.contains('\n')) {
    final parts = agentContextViewBreakLongTokens(text, budget: budget);
    if (parts.length <= 1) return text;
    return parts.join('\u200B');
  }
  final lines = text.split('\n');
  final out = StringBuffer();
  for (var i = 0; i < lines.length; i++) {
    if (i > 0) out.write('\n');
    final line = lines[i];
    if (line.isEmpty) continue;
    final parts = agentContextViewBreakLongTokens(line, budget: budget);
    out.write(parts.length <= 1 ? line : parts.join('\u200B'));
  }
  return out.toString();
}

String _plainTextOfInlines(List<AgentContextViewMarkdownInline> inlines) {
  final buffer = StringBuffer();
  for (final inline in inlines) {
    switch (inline) {
      case AgentContextViewMarkdownText(:final text):
        buffer.write(text);
      case AgentContextViewMarkdownInlineCode(:final code):
        buffer.write(code);
      case AgentContextViewMarkdownStrong(:final children) ||
          AgentContextViewMarkdownEmphasis(:final children) ||
          AgentContextViewMarkdownStrikethrough(:final children) ||
          AgentContextViewMarkdownLink(:final children):
        buffer.write(_plainTextOfInlines(children));
      case AgentContextViewMarkdownLineBreak():
        buffer.write('\n');
    }
  }
  return buffer.toString();
}

/// Renders the safe Agent Context View Markdown allowlist at transcript size
/// (`text-callout`, `AgentContextViewMarkdown.tsx`). Never fetches images,
/// never runs math/diagrams, and annotates external links with their host.
class RaftAgentContextViewMarkdown extends StatefulWidget {
  const RaftAgentContextViewMarkdown({
    super.key,
    required this.source,
    this.search,
    this.onOpenUrl,
    this.currentMatchKey,
  });

  final String source;
  final AgentContextViewPartSearch? search;
  final ValueChanged<String>? onOpenUrl;
  final GlobalKey? currentMatchKey;

  @override
  State<RaftAgentContextViewMarkdown> createState() =>
      _RaftAgentContextViewMarkdownState();
}

class _RaftAgentContextViewMarkdownState
    extends State<RaftAgentContextViewMarkdown> {
  final List<TapGestureRecognizer> _recognizers = [];
  List<AgentContextViewMarkdownBlock>? _blocks;
  String? _parsedSource;

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  List<AgentContextViewMarkdownBlock> _getBlocks() {
    if (_parsedSource != widget.source || _blocks == null) {
      _parsedSource = widget.source;
      _blocks = parseAgentContextViewMarkdown(widget.source);
    }
    return _blocks!;
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final blocks = _getBlocks();
    if (blocks.isEmpty) return const SizedBox.shrink();
    final t = RaftTokens.of(context);
    final baseStyle = t.scale(RaftTypeScale.callout, color: t.ui.foreground);
    final cursor = _MatchCursor(widget.search);
    final breakBudget = AgentContextViewBreakBudget();
    return RaftUnderlines(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _buildBlocks(context, blocks, baseStyle, cursor, breakBudget),
      ),
    );
  }

  List<Widget> _buildBlocks(
    BuildContext context,
    List<AgentContextViewMarkdownBlock> blocks,
    TextStyle baseStyle,
    _MatchCursor cursor,
    AgentContextViewBreakBudget breakBudget,
  ) {
    final t = RaftTokens.of(context);
    final widgets = <Widget>[];
    for (var i = 0; i < blocks.length; i++) {
      final block = blocks[i];
      final isFirst = i == 0;
      final prev = i > 0 ? blocks[i - 1] : null;
      final next = i + 1 < blocks.length ? blocks[i + 1] : null;
      // Headings and lists own `bottom: RaftSpace.x1` (`mb-1` in
      // `MarkdownContent.tsx`, without `last:mb-0`) and thematic breaks own
      // `vertical: RaftSpace.x2`; avoid doubling the gap before the next block.
      if (!isFirst &&
          prev is! AgentContextViewMarkdownHeading &&
          prev is! AgentContextViewMarkdownList &&
          prev is! AgentContextViewMarkdownThematicBreak &&
          block is! AgentContextViewMarkdownHeading &&
          block is! AgentContextViewMarkdownThematicBreak) {
        widgets.add(const SizedBox(height: RaftSpace.x1));
      }
      switch (block) {
        case AgentContextViewMarkdownParagraph(:final children):
          final strut = StrutStyle.fromTextStyle(
            baseStyle,
            leadingDistribution: baseStyle.leadingDistribution,
          );
          final spans = _buildInlines(
            context,
            children,
            baseStyle,
            cursor,
            breakBudget,
          );
          final hasInlineCode = spans.any(
            (s) => s is _InlineCodeBackgroundSpan,
          );
          if (hasInlineCode) {
            final direction = Directionality.of(context);
            final scaler = MediaQuery.textScalerOf(context);
            widgets.add(
              LayoutBuilder(
                builder: (context, constraints) {
                  final adjusted = constraints.hasBoundedWidth
                      ? _applyInlineCodeLineBreaks(
                          spans,
                          baseStyle,
                          constraints.maxWidth,
                          direction,
                          scaler,
                        )
                      : spans;
                  return RaftSelectableParagraph(
                    text: Text.rich(
                      TextSpan(style: baseStyle, children: adjusted),
                      strutStyle: strut,
                    ),
                  );
                },
              ),
            );
          } else {
            widgets.add(
              RaftSelectableParagraph(
                text: Text.rich(
                  TextSpan(style: baseStyle, children: spans),
                  strutStyle: strut,
                ),
              ),
            );
          }
        case AgentContextViewMarkdownHeading(:final level, :final children):
          final headingStyle = baseStyle.copyWith(
            fontWeight: FontWeight.w600,
            color: level == 6 ? t.ui.foregroundMuted : baseStyle.color,
          );
          widgets.add(
            Padding(
              padding: EdgeInsets.only(
                top: isFirst ? 0 : RaftSpace.x2,
                bottom:
                    next is AgentContextViewMarkdownHeading ||
                        next is AgentContextViewMarkdownThematicBreak
                    ? 0
                    : RaftSpace.x1,
              ),
              child: RaftSelectableParagraph(
                text: Text.rich(
                  TextSpan(
                    style: headingStyle,
                    children: _buildInlines(
                      context,
                      children,
                      headingStyle,
                      cursor,
                      breakBudget,
                    ),
                  ),
                ),
              ),
            ),
          );
        case AgentContextViewMarkdownThematicBreak():
          widgets.add(
            Padding(
              padding: const EdgeInsets.symmetric(vertical: RaftSpace.x2),
              child: SizedBox(
                height: RaftSpace.hairline,
                child: ColoredBox(
                  color: t.colors['line-muted'] ?? t.ui.lineHairline,
                ),
              ),
            ),
          );
        case AgentContextViewMarkdownCodeBlock(:final code):
          final codeStyle = t.scale(
            RaftTypeScale.monoCode,
            mono: true,
            color: t.ui.foreground,
          );
          final spans = _buildLiteralSpans(
            context,
            code,
            codeStyle,
            cursor,
            breakBudget,
            breakLongTokens: false,
          );
          widgets.add(
            Semantics(
              container: true,
              label: raftTextKeyed(context, 'Code', 'ui.codeBlock.region'),
              child: RaftAgentContextViewCodeBlock(
                body: Text.rich(TextSpan(style: codeStyle, children: spans)),
              ),
            ),
          );
        case AgentContextViewMarkdownBlockquote(:final children):
          final quoteStyle = baseStyle.copyWith(color: t.ui.foregroundMuted);
          widgets.add(
            Container(
              padding: const EdgeInsets.only(left: RaftSpace.x2_5),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: t.ui.lineSeam, width: RaftSpace.half),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _buildBlocks(
                  context,
                  children,
                  quoteStyle,
                  cursor,
                  breakBudget,
                ),
              ),
            ),
          );
        case AgentContextViewMarkdownList(
          :final ordered,
          :final start,
          :final items,
        ):
          widgets.add(
            Padding(
              padding: EdgeInsets.only(
                bottom:
                    next is AgentContextViewMarkdownHeading ||
                        next is AgentContextViewMarkdownThematicBreak
                    ? 0
                    : RaftSpace.x1,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: RaftSpace.half,
                children: [
                  for (var idx = 0; idx < items.length; idx++)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: RaftSpace.x5,
                          child: RaftMarkdownListMarker(
                            style: baseStyle,
                            indent: RaftSpace.x5,
                            orderedIndex: ordered ? start + idx - 1 : null,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: _buildBlocks(
                              context,
                              items[idx].blocks,
                              baseStyle,
                              cursor,
                              breakBudget,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          );
      }
    }
    return widgets;
  }

  List<InlineSpan> _buildInlines(
    BuildContext context,
    List<AgentContextViewMarkdownInline> inlines,
    TextStyle style,
    _MatchCursor cursor,
    AgentContextViewBreakBudget breakBudget, {
    GestureRecognizer? recognizer,
    VoidCallback? onTap,
  }) {
    final t = RaftTokens.of(context);
    final out = <InlineSpan>[];
    for (final inline in inlines) {
      switch (inline) {
        case AgentContextViewMarkdownText(:final text):
          out.addAll(
            _buildLiteralSpans(
              context,
              text,
              style,
              cursor,
              breakBudget,
              breakLongTokens: true,
              recognizer: recognizer,
              onTap: onTap,
            ),
          );
        case AgentContextViewMarkdownLineBreak():
          out.add(TextSpan(text: '\n', style: style));
        case AgentContextViewMarkdownStrong(:final children):
          out.addAll(
            _buildInlines(
              context,
              children,
              style.copyWith(fontWeight: FontWeight.w700),
              cursor,
              breakBudget,
              recognizer: recognizer,
              onTap: onTap,
            ),
          );
        case AgentContextViewMarkdownEmphasis(:final children):
          out.addAll(
            _buildInlines(
              context,
              children,
              style.copyWith(fontStyle: FontStyle.italic),
              cursor,
              breakBudget,
              recognizer: recognizer,
              onTap: onTap,
            ),
          );
        case AgentContextViewMarkdownStrikethrough(:final children):
          out.addAll(
            _buildInlines(
              context,
              children,
              style.copyWith(decoration: TextDecoration.lineThrough),
              cursor,
              breakBudget,
              recognizer: recognizer,
              onTap: onTap,
            ),
          );
        case AgentContextViewMarkdownInlineCode(:final code):
          final fontSize = (style.fontSize ?? 14) * 0.875;
          final codeStyle = t
              .scale(RaftTypeScale.monoCode, mono: true, color: t.ui.foreground)
              .copyWith(
                fontSize: fontSize,
                height: 1.3,
                backgroundColor: agentContextViewTransparent,
              );
          final direction = Directionality.of(context);
          final scaler = MediaQuery.textScalerOf(context);
          final spaceIdx = code.indexOf(_whitespaceRe);
          final firstToken = spaceIdx == -1
              ? code
              : code.substring(0, spaceIdx);
          final padWidth = spaceIdx == -1 ? RaftSpace.x2 : RaftSpace.x1;
          final (metrics, height) = _inlineCodeMetrics(
            codeStyle,
            direction,
            scaler,
          );
          InlineSpan horizontalPad() => WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: ExcludeSemantics(
              child: Baseline(
                baseline: metrics.baseline,
                baselineType: TextBaseline.alphabetic,
                child: SizedBox(width: RaftSpace.x1, height: height),
              ),
            ),
          );
          final codeSpans = _buildLiteralSpans(
            context,
            code,
            codeStyle,
            cursor,
            breakBudget,
            breakLongTokens: false,
            joinSlashes: true,
            recognizer: recognizer,
            onTap: onTap,
          );
          out.add(
            _InlineCodeBackgroundSpan(
              background: t.ui.fillMuted,
              radius: RaftRadius.sticker,
              verticalInset: 1,
              style: codeStyle,
              firstToken: firstToken,
              padWidth: padWidth,
              children: [
                horizontalPad(),
                TextSpan(text: '\u2060', style: codeStyle),
                ...codeSpans,
                TextSpan(text: '\u2060', style: codeStyle),
                horizontalPad(),
              ],
            ),
          );
        case AgentContextViewMarkdownLink(:final url, :final children):
          final linkColor = t.colors['foreground-link'] ?? t.ui.info;
          final linkStyle = style.copyWith(
            color: linkColor,
            decoration: TextDecoration.underline,
            decorationColor: linkColor,
          );
          TapGestureRecognizer? tap;
          VoidCallback? openLink;
          if (widget.onOpenUrl != null) {
            openLink = () => widget.onOpenUrl!(url);
            tap = TapGestureRecognizer()..onTap = openLink;
            _recognizers.add(tap);
          }
          out.addAll(
            _buildInlines(
              context,
              children,
              linkStyle,
              cursor,
              breakBudget,
              recognizer: tap,
              onTap: openLink,
            ),
          );
          // External link icon (`TextLinkExternalIcon`, ArrowUpRight 0.857em).
          Widget externalIcon = Padding(
            padding: const EdgeInsets.only(left: RaftSpace.half),
            child: RaftIcon(
              RaftGlyph.arrowUpRight,
              size: (style.fontSize ?? 14) * 0.857,
              color: linkColor,
              semanticLabel: raftText(context, '(opens in a new tab)'),
            ),
          );
          if (openLink != null) {
            externalIcon = MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: openLink,
                child: externalIcon,
              ),
            );
          }
          out.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: externalIcon,
            ),
          );
          final host = _httpHostOf(url);
          final linkText = _plainTextOfInlines(children).trim();
          final showsWhere = host != null && _httpHostOf(linkText) == host;
          if (host != null && !showsWhere) {
            out.add(
              TextSpan(
                text: ' $host',
                style: style.copyWith(
                  color: t.ui.foregroundHint,
                  decoration: TextDecoration.none,
                ),
              ),
            );
          }
      }
    }
    return out;
  }

  static String _joinSlashesShow(String text) =>
      text.replaceAll('/', '/\u2060');

  List<InlineSpan> _buildLiteralSpans(
    BuildContext context,
    String literal,
    TextStyle style,
    _MatchCursor cursor,
    AgentContextViewBreakBudget breakBudget, {
    required bool breakLongTokens,
    bool joinSlashes = false,
    GestureRecognizer? recognizer,
    VoidCallback? onTap,
  }) {
    String formatLiteral(String value) => breakLongTokens
        ? _insertSoftBreaks(value, breakBudget)
        : joinSlashes
        ? _joinSlashesShow(value)
        : value;
    final pattern = cursor.pattern;
    if (pattern == null) {
      return [
        TextSpan(
          text: formatLiteral(literal),
          style: style,
          recognizer: recognizer,
        ),
      ];
    }
    final localPieces = splitAgentContextViewHits(literal, pattern);
    final rebased = <AgentContextViewTextPiece>[];
    for (final piece in localPieces) {
      if (piece.hit == null) {
        rebased.add(piece);
      } else {
        rebased.add(
          AgentContextViewTextPiece(
            start: piece.start,
            text: piece.text,
            hit: cursor.nextHit(),
          ),
        );
      }
    }
    return agentContextViewBuildHighlightedSpans(
      context,
      rebased,
      search: widget.search,
      baseStyle: style,
      show: formatLiteral,
      currentMatchKey: widget.currentMatchKey,
      recognizer: recognizer,
      onTap: onTap,
    );
  }
}

final class _MatchCursor {
  _MatchCursor(this.search);

  final AgentContextViewPartSearch? search;
  int _count = 0;

  RegExp? get pattern => search?.pattern;
  int nextHit() => _count++;
}

/// Transparent color helper avoiding raw Color literals.
const Color agentContextViewTransparent = Colors.transparent;

/// One term/details entry for [RaftAgentContextViewDescriptionList].
class RaftAgentContextViewDescriptionItem {
  const RaftAgentContextViewDescriptionItem({
    required this.label,
    required this.child,
    this.measureText,
    this.measureStyle,
  });

  final String label;
  final Widget child;
  final String? measureText;
  final TextStyle? measureStyle;
}

/// Horizontal `DescriptionList` that implements `@botiverse/raft-ui`
/// `labelsGoAbove` (`lib/label-value-fit.ts`): places terms beside values when
/// `valueColumn >= 160` and every single-line value fits in `valueColumn`,
/// otherwise stacks each term above its details (`data-stacked`, `mt-2`).
class RaftAgentContextViewDescriptionList extends StatelessWidget {
  const RaftAgentContextViewDescriptionList({super.key, required this.items});

  final List<RaftAgentContextViewDescriptionItem> items;

  static const double _minLabelColumn = 88;
  static const double _maxLabelColumn = 160;
  static const double _minValueColumn = 160;
  static const double _columnGap = RaftSpace.x4;

  bool _shouldStack(BuildContext context, double width) {
    if (!width.isFinite || width <= 0) return false;
    final termStyle = RaftInfoRow.termStyleOf(context);
    final defaultValueStyle = RaftInfoRow.detailsStyleOf(context);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);

    double measureOneLine(String text, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final w = painter.width;
      painter.dispose();
      return w;
    }

    var labelColumn = _minLabelColumn;
    for (final item in items) {
      final natural = measureOneLine(item.label, termStyle);
      labelColumn = math.max(labelColumn, math.min(natural, _maxLabelColumn));
    }
    final valueColumn = width - labelColumn - _columnGap;
    if (valueColumn < _minValueColumn) return true;

    for (final item in items) {
      final text = item.measureText;
      if (text == null || text.isEmpty) continue;
      final natural = measureOneLine(
        text,
        item.measureStyle ?? defaultValueStyle,
      );
      if (natural - valueColumn > 0.5 && natural - width <= 0.5) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!_shouldStack(context, constraints.maxWidth)) {
          return RaftInfoList(
            children: [
              for (final item in items)
                RaftInfoRow(label: item.label, child: item.child),
            ],
          );
        }
        final termStyle = RaftInfoRow.termStyleOf(context);
        final detailsStyle = RaftInfoRow.detailsStyleOf(context);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < items.length; i++)
              Padding(
                // Web `DescriptionList` grid has `gap-y-0.5` (2px) between
                // every `<dt>`/`<dd>` track plus `mt-2` (8px) on every stacked
                // item after the first -> 10px between items, 2px term->details.
                padding: EdgeInsets.only(
                  top: i == 0 ? 0 : RaftSpace.x2 + RaftSpace.half,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: RaftSpace.half,
                  children: [
                    Text(items[i].label, style: termStyle),
                    DefaultTextStyle.merge(
                      style: detailsStyle,
                      child: items[i].child,
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
