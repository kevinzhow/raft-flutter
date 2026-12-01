import 'package:flutter/material.dart';

import 'icons.dart';
import 'localization.dart';
import 'recipe_surface.dart';
import 'recipes/recipe_runtime.dart';
import 'recipes/steps_css.g.dart';
import 'theme.dart';

enum RaftStepStatus { wait, process, finish, error }

@immutable
class RaftStep {
  const RaftStep({required this.title, this.description, this.status});
  final String title;
  final String? description;
  final RaftStepStatus? status;
}

class RaftSteps extends StatelessWidget {
  const RaftSteps({
    super.key,
    required this.steps,
    required this.current,
    this.status = RaftStepStatus.process,
    this.semanticLabel,
  });

  final List<RaftStep> steps;
  final int current;
  final RaftStepStatus status;
  final String? semanticLabel;

  static const double wideBreakpoint = 640;

  RaftStepStatus _statusOf(int index) =>
      steps[index].status ??
      (index < current
          ? RaftStepStatus.finish
          : index > current
          ? RaftStepStatus.wait
          : status);

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return LayoutBuilder(
      builder: (context, constraints) =>
          _buildPublished(context, t, constraints),
    );
  }

  Widget _buildPublished(
    BuildContext context,
    RaftTokens t,
    BoxConstraints constraints,
  ) {
    final viewport = MediaQuery.sizeOf(context);
    final containerWidth = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : null;
    final states = t.recipeStates().copyWith(
      viewportWidth: viewport.width,
      viewportHeight: viewport.height,
      containerWidth: containerWidth,
    );
    final rt = t.recipeTokens;
    final slots = RaftStepsCssRecipe.resolve(states: states, tokens: rt);
    // ignore: raft_lints/avoid_render_index_assertion -- The generated Steps schema always emits all eleven slots; no async/server data participates.
    final root = slots['root']!;
    final wide = switch (slots['content']?['display']) {
      CssKeyword(value: 'contents') => true,
      _ => false,
    };
    final items = [
      for (var i = 0; i < steps.length; i++)
        _PublishedStep(
          step: steps[i],
          index: i + 1,
          status: _statusOf(i),
          isCurrent: i == current,
          wide: wide,
          slots: RaftStepsCssRecipe.resolve(
            status: RaftStepsCssStatus.values[_statusOf(i).index],
            last: i == steps.length - 1,
            states: states,
            tokens: rt,
          ),
        ),
    ];
    return Semantics(
      label: semanticLabel == null ? null : raftText(context, semanticLabel!),
      container: true,
      child: RaftRecipeBox(
        style: root,
        tokens: rt,
        width: containerWidth,
        child: wide
            ? Wrap(runSpacing: root.rowGap ?? 0, children: items)
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [for (final item in items) Expanded(child: item)],
              ),
      ),
    );
  }
}

class _PublishedStep extends StatelessWidget {
  const _PublishedStep({
    required this.step,
    required this.index,
    required this.status,
    required this.isCurrent,
    required this.wide,
    required this.slots,
  });
  final RaftStep step;
  final int index;
  final RaftStepStatus status;
  final bool isCurrent, wide;
  final Map<String, RaftSlotStyle> slots;

  Widget box(
    BuildContext context,
    String name, {
    Widget? child,
    double? width,
  }) {
    // ignore: raft_lints/avoid_render_index_assertion -- The generated Steps schema always emits all eleven slots; no async/server data participates.
    final style = slots[name]!;
    return Padding(
      padding: style.margin,
      child: RaftRecipeBox(
        style: style,
        tokens: RaftTokens.of(context).recipeTokens,
        width: width,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = t.recipeTokens;
    // ignore: raft_lints/avoid_render_index_assertion -- The generated Steps schema always emits all eleven slots; no async/server data participates.
    final indicator = slots['indicator']!;
    // ignore: raft_lints/avoid_render_index_assertion -- The generated Steps schema always emits all eleven slots; no async/server data participates.
    final icon = slots['icon']!;
    final marker = RaftRecipeBox(
      style: indicator,
      tokens: rt,
      alignment: Alignment.center,
      child: switch (status) {
        RaftStepStatus.finish || RaftStepStatus.error => RaftIcon(
          status == RaftStepStatus.finish ? RaftGlyph.check : RaftGlyph.x,
          size: icon.width!,
          color: icon.color?.resolve(rt),
        ),
        _ => Text('$index'),
      },
    );
    final title = box(
      context,
      'title',
      child: Text(raftText(context, step.title)),
    );
    final description = step.description == null
        ? null
        : box(context, 'description', child: Text(step.description!));
    // ignore: raft_lints/avoid_render_index_assertion -- The generated Steps schema always emits all eleven slots; no async/server data participates.
    final connector = slots['connector']!;
    final hasConnector =
        connector['display'] is! CssKeyword ||
        (connector['display'] as CssKeyword).value != 'none';
    Widget line() => box(context, 'connector', width: double.infinity);
    Widget contents;
    if (wide) {
      // ignore: raft_lints/avoid_render_index_assertion -- The generated Steps schema always emits all eleven slots; no async/server data participates.
      final columns = slots['item']!['grid-template-columns'] as CssSeq;
      final connectorColumn = hasConnector
          ? (columns.items.last as CssNum).value
          : null;
      contents = IntrinsicWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                marker,
                Expanded(child: title),
                if (hasConnector)
                  SizedBox(width: connectorColumn, child: line()),
              ],
            ),
            if (description != null)
              Padding(
                padding: EdgeInsets.only(left: indicator.width!),
                child: description,
              ),
          ],
        ),
      );
    } else {
      contents = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              marker,
              if (hasConnector) Expanded(child: line()),
            ],
          ),
          box(
            context,
            'content',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, ?description],
            ),
          ),
        ],
      );
    }
    return _semantic(
      context,
      step,
      status,
      isCurrent,
      box(context, 'item', child: contents),
    );
  }
}

Widget _semantic(
  BuildContext context,
  RaftStep step,
  RaftStepStatus status,
  bool isCurrent,
  Widget child,
) => Semantics(
  container: true,
  label: step.title,
  hint: switch (status) {
    RaftStepStatus.finish => raftText(context, 'Completed'),
    RaftStepStatus.error => raftText(context, 'Failed'),
    _ => null,
  },
  selected: isCurrent,
  child: child,
);
