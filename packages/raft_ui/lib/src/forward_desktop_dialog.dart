import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'raft_underline.dart';
import 'design_primitives.dart';
import 'error_presentation.dart' show RaftErrorBanner;
import 'form_controls.dart' show RaftPrefixedInput;
import 'icons.dart';
import 'recipes/input_group.g.dart' show RaftInputGroupRecipeVariant;
import 'theme.dart';

Color _rule(RaftTokens t) => t.colors['line-muted']!;

Color _panel(RaftTokens t) => t.colors['layer-dialog']!;

TextStyle _label(RaftTokens t) => TextStyle(
  fontFamily: t.headingFont,
  fontSize: 12,
  height: 16 / 12,
  fontWeight: FontWeight.w700,
  color: t.strong,
  leadingDistribution: TextLeadingDistribution.even,
);

class RaftForwardDesktopDialog extends StatelessWidget {
  const RaftForwardDesktopDialog({
    super.key,
    required this.title,
    required this.subtitle,
    required this.close,
    required this.search,
    required this.selectedLabel,
    required this.rows,
    required this.preview,
    required this.noteLabel,
    required this.note,
    this.clearLabel,
    this.onClear,
    this.showClear = false,
    this.error,
    this.warnings = const [],
  });

  final String title, subtitle, selectedLabel, noteLabel;
  final String? clearLabel, error;

  final List<Widget> warnings;

  final Widget close;

  final Widget search;

  final bool showClear;
  final VoidCallback? onClear;

  final List<Widget> rows;

  final Widget preview;

  final Widget note;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final size = MediaQuery.sizeOf(context);
    final width = math.min(
      size.width - 32,
      (size.width * .6).clamp(768.0, 960.0),
    );
    final height = math.min(
      size.height - 32,
      (size.height * .72).clamp(480.0, 736.0),
    );
    final side = (size.width * .24).clamp(304.0, 352.0);
    final rule = _rule(t);
    final panel = _panel(t);
    final label = _label(t);
    return Center(
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          key: const ValueKey('forward-dialog'),
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: panel,
            border: Border.all(color: rule, width: 1),
            borderRadius: BorderRadius.circular(8),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: rule, width: 2)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: RaftTypography.heading(
                              t,
                              size: 16,
                              line: 24,
                            ),
                          ),
                          Text(
                            subtitle,
                            style: RaftTypography.mono(
                              t,
                              size: 12,
                              line: 16,
                              color: t.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    close,
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: side,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border(
                          right: BorderSide(color: rule, width: 2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          search,
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 24,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  selectedLabel,
                                  key: const ValueKey('forward-selected-count'),
                                  style: label,
                                ),
                                if (showClear)
                                  GestureDetector(
                                    onTap: onClear,
                                    child: RaftUnderlinedText(
                                      clearLabel ?? '',
                                      style: label,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: ListView(
                              padding: EdgeInsets.zero,
                              children: [
                                for (final (i, row) in rows.indexed) ...[
                                  if (i > 0) const SizedBox(height: 6),
                                  row,
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final warning in warnings)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 12,
                                      ),
                                      child: warning,
                                    ),
                                  preview,
                                ],
                              ),
                            ),
                          ),
                          _NoteBar(
                            noteLabel: noteLabel,
                            note: note,
                            error: error,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoteBar extends StatelessWidget {
  const _NoteBar({required this.noteLabel, required this.note, this.error});
  final String noteLabel;
  final Widget note;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _panel(t),
        border: Border(top: BorderSide(color: _rule(t), width: 2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Text(noteLabel, style: _label(t)),
          if (error != null) RaftErrorBanner(error!, small: true, bold: true),
          note,
        ],
      ),
    );
  }
}

class RaftForwardDesktopSearch extends StatelessWidget {
  const RaftForwardDesktopSearch({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.placeholder,
    required this.onChanged,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final String placeholder;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => RaftPrefixedInput(
    prefix: '',
    leadingIcon: RaftGlyph.search,
    controller: controller,
    focusNode: focusNode,
    hintText: placeholder,
    semanticLabel: placeholder,
    autofocus: true,
    onChanged: onChanged,
    controlWeight: FontWeight.w700,
    variant: RaftInputGroupRecipeVariant.default_,
  );
}
