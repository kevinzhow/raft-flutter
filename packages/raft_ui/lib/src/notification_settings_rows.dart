import 'package:flutter/material.dart';

import 'banner.dart';
import 'localization.dart';
import 'raft/list_row.dart';
import 'raft/ui_tokens.dart';
import 'select_field.dart';
import 'space.dart';
import 'theme.dart';
import 'tokens/tokens.dart';

const double raftSettingsRowNarrowWidth = 512;

const double _fitMin = 176, _fitMax = 320, _belowMax = 384;

@immutable
class RaftSettingsRowSpec {
  const RaftSettingsRowSpec({
    this.key,
    this.title,
    this.titleTrailing,
    this.description,
    this.body = const [],
    this.control,
    this.controlBelow = false,
    this.wrapNarrow = true,
    this.attached = false,
    this.status,
    this.wrap,
  });
  final Key? key;
  final String? title;

  final Widget? titleTrailing;
  final String? description;

  final List<Widget> body;

  final Widget? control;

  final bool controlBelow;

  final bool wrapNarrow;

  final bool attached;

  final Widget? status;

  final Widget Function(Widget row)? wrap;
}

class RaftSettingsRowGroup extends StatelessWidget {
  const RaftSettingsRowGroup({super.key, required this.rows});
  final List<RaftSettingsRowSpec> rows;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final narrow =
          constraints.maxWidth.isFinite &&
          constraints.maxWidth <
              MediaQuery.textScalerOf(context)
                  .scale(raftSettingsRowNarrowWidth);
      return RaftListRowGroup(
        children: [
          for (var i = 0; i < rows.length; i++)
            KeyedSubtree(
              key: rows[i].key,
              child: _wrapped(
                rows[i],
                _row(context, rows[i], narrow, i > 0 && !rows[i].attached),
              ),
            ),
        ],
      );
    },
  );

  static Widget _wrapped(RaftSettingsRowSpec row, Widget built) =>
      row.wrap?.call(built) ?? built;

  Widget _row(
    BuildContext context,
    RaftSettingsRowSpec row,
    bool narrow,
    bool rule,
  ) {
    final below =
        row.control != null && (row.controlBelow || narrow && row.wrapNarrow);
    final title = row.title;
    return RaftListRow(
      variant: RaftListRowVariant.plain,
      interactive: false,
      topRule: rule,
      children: [
        RaftListRowBody(
          children: [
            if (title != null)
              row.titleTrailing == null
                  ? RaftListRowTitle(title)
                  : Wrap(
                      spacing: RaftSpace.x2,
                      runSpacing: RaftSpace.x1,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [RaftListRowTitle(title), row.titleTrailing!],
                    ),
            if (row.description != null)
              RaftListRowDescription(row.description!, wrap: true),
            if (row.status != null) row.status!,
            if (below)
              Padding(
                padding: const EdgeInsets.only(top: RaftSpace.x2),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: _belowMax),
                    child: _ControlWidth(below: true, child: row.control!),
                  ),
                ),
              ),
            for (final child in row.body)
              Padding(
                padding: const EdgeInsets.only(top: RaftSpace.x2),
                child: child,
              ),
          ],
        ),
        if (row.control != null && !below)
          _ControlWidth(below: false, child: row.control!),
      ],
    );
  }
}

class _ControlWidth extends InheritedWidget {
  const _ControlWidth({required this.below, required super.child});
  final bool below;
  static bool belowOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ControlWidth>()?.below ??
      true;
  @override
  bool updateShouldNotify(_ControlWidth old) => old.below != below;
}

class RaftSettingsSelect<T> extends StatelessWidget {
  const RaftSettingsSelect({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.label,
    this.placeholder,
  });
  final T? value;
  final List<RaftSelectItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? label, placeholder;

  @override
  Widget build(BuildContext context) {
    final select = RaftSelectField<T>(
      value: value,
      items: items,
      onChanged: onChanged,
      label: label == null ? null : raftText(context, label!),
      placeholder: placeholder == null
          ? 'Select...'
          : raftText(context, placeholder!),
    );
    if (_ControlWidth.belowOf(context)) return select;
    final style = RaftTokens.of(context)
        .scale(RaftTypeScale.body, weight: FontWeight.w500);
    var widest = 0.0;
    for (final label in [
      for (final item in items) item.label,
      if (placeholder != null) raftText(context, placeholder!),
    ]) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    final width =
        (widest +
                RaftSpace.x3 * 2 +
                RaftSpace.x4 +
                RaftSpace.x2 +
                RaftSpace.hairline * 2 +
                RaftSpace.x1)
            .clamp(_fitMin, _fitMax)
            .toDouble();
    return SizedBox(width: width, child: select);
  }
}

enum RaftTestNotificationResult { shown, notShown, unconfirmed, failed }

class RaftTestNotificationBanner extends StatelessWidget {
  const RaftTestNotificationBanner({
    super.key,
    required this.result,
    required this.message,
  });
  final RaftTestNotificationResult result;

  final String message;

  @override
  Widget build(BuildContext context) => RaftBanner(
    key: ValueKey('test-notification-${result.name}'),
    status: switch (result) {
      RaftTestNotificationResult.shown => RaftBannerRecipeStatus.success,
      RaftTestNotificationResult.unconfirmed => RaftBannerRecipeStatus.info,
      _ => RaftBannerRecipeStatus.warning,
    },
    size: RaftBannerRecipeSize.sm,
    description: message,
  );
}
