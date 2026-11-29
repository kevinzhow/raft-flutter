// Source: botiverse/web packages/web/src/components/channel/ChannelConversionStrip.tsx
// at v1.33.1-source.1 (da842d091).
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:raft_ui/raft_ui.dart';

import 'channel_conversion_contract.dart';

/// `h-10`: the strip is one line, 40px tall with a mouse, at every width.
const _stripHeight = 40.0;

/// `gap-2.5` between the strip's parts.
const _stripGap = 10.0;

/// `ps-4 pe-2 md:ps-5 md:pe-3`.
const _stripPadStart = 16.0, _stripPadStartWide = 20.0;
const _stripPadEnd = 8.0, _stripPadEndWide = 12.0;

/// `size-4`: the spinner's slot, and the steps' mark, at the 16px icon size.
const _markSize = 16.0;

/// `w-20`: the bar beside the title.
const _barWidth = 80.0;

/// `@max-[560px]:hidden`: the width of conversation the bar gives way under.
const _barHidesAtOrUnder = 560.0;

/// `w-[300px]`: the steps popover.
const _popoverWidth = 300.0;

/// `sideOffset={4}`, and `max-w-[calc(100vw-2rem)]` as collision padding.
const _popoverGap = 4.0, _popoverEdge = 16.0;

/// `mt-3` over the steps and `stack-y-2` between them.
const _stepsTop = 12.0, _stepGap = 8.0;

/// Only reached when the callout scale carries no size of its own.
const _calloutFallbackSize = 14.0;


/// A channel being made an external channel, at the top of its conversation
/// (Kirby, design DRI, 2026-11-19). Conversion starts on its own when someone
/// connects outside people or another server, so it is a status of the
/// channel, not a setting: it lives beside the messages, not in the details.
///
/// - Running: a strip like the announcement strip, on paper with one seam
///   under it, one line at every width and 40px tall: a spinner, the title
///   (truncates first), a short bar (given up under a 560px wide
///   conversation), the percentage in tabular figures, and View. View opens a
///   popover anchored to the strip with the five steps and Cancel, which asks
///   before it cancels.
/// - Failed, or its status cannot be read: a [RaftPanelNotice] with Retry or
///   View latest status.
/// - Done: the strip goes away by itself.
///
/// Web's `ChannelConversionStatus`: the controller's state in, nothing fetched
/// here. The host decides who sees it at all.
class ChannelConversionStrip extends StatefulWidget {
  const ChannelConversionStrip({
    super.key,
    required this.channelName,
    this.job = const {},
    this.admissionPending = false,
    this.connectionWarning = false,
    this.observationSettled = false,
    this.error,
    this.retryBusy = false,
    this.cancelBusy = false,
    this.onRetry,
    this.onCancel,
    this.onCheckStatus,
  });

  final String channelName;

  /// The conversion receipt ([ChannelConversionSnapshot.job]), empty when the
  /// command has not got one yet.
  final Map<String, dynamic> job;

  /// Admitted on the server but no job yet (waiting for the source lock).
  final bool admissionPending;

  /// The conversion's status could not be read.
  final bool connectionWarning;

  /// [connectionWarning] has lasted long enough that the outcome is unknown,
  /// not only late.
  final bool observationSettled;

  /// The failure to say, as the server worded it.
  final String? error;
  final bool retryBusy, cancelBusy;

  /// Null where the action is not offered, as Web passes `undefined`.
  final VoidCallback? onRetry, onCheckStatus;
  final Future<void> Function()? onCancel;

  @override
  State<ChannelConversionStrip> createState() => _ChannelConversionStripState();
}

class _ChannelConversionStripState extends State<ChannelConversionStrip> {
  final steps = MenuController();
  final anchorKey = GlobalKey();
  final viewFocus = FocusNode(debugLabel: 'channel conversion strip view');

  @override
  void dispose() {
    viewFocus.dispose();
    super.dispose();
  }

  bool get failed => widget.job['status'] == 'failed';
  String get phase =>
      widget.job['phase'] as String? ??
      (widget.admissionPending ? 'prepare' : '');
  int get progress => widget.job.isEmpty && widget.admissionPending
      ? 0
      : conversionProgress(phase);

  /// Web `conversionErrorMessage`: the "uploads still going" refusal gets its
  /// own counted sentence, every other failure is the server's own words.
  String? displayError(BuildContext context) {
    final error = widget.error;
    // Web reads the error as a truth test, so an empty string is no failure
    // to report and draws no notice.
    if (error != null && error.isEmpty) return null;
    final count = conversionUploadsInFlight(
      error,
      switch (widget.job['progress']) {
        final Map<String, dynamic> it => it,
        // A map that arrived with a looser type still carries the count.
        final Map<Object?, Object?> it => {
          for (final entry in it.entries) '${entry.key}': entry.value,
        },
        _ => const {},
      },
    );
    if (count == null) return error;
    return count == 1
        ? raftText(
            context,
            'One attachment is still uploading. Wait for the upload to '
            'finish or cancel it in the channel, then retry.',
          )
        : raftFormat(
            context,
            '{count} attachments are still uploading. Wait for the upload to '
            'finish or cancel it in the channel, then retry.',
            {'count': count},
          );
  }

  Future<void> confirmCancel(BuildContext context) async {
    final cancel = widget.onCancel;
    if (cancel == null) return;
    steps.close();
    await RaftConfirmDialog.show(
      context,
      RaftConfirmDialog(
        surfaceKey: const ValueKey('channel-conversion-cancel-confirm-dialog'),
        title: raftText(context, 'Cancel connecting?'),
        message: raftFormat(
          context,
          '#{name} goes back to how it was before.',
          {'name': widget.channelName},
        ),
        confirmLabel: raftText(context, 'Cancel connecting'),
        cancelLabel: raftText(context, 'Keep connecting'),
        loadingLabel: raftText(context, 'Rolling back…'),
        confirmVariant: RaftButtonRecipeVariant.warning,
        initialFocusCancel: true,
        confirmKey: const ValueKey('channel-conversion-cancel-confirm'),
        onConfirm: cancel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final title = raftText(context, 'Connecting with people outside…');
    final error = displayError(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.connectionWarning) _connectionWarning(context),
        if (error != null) _failure(context, error),
        if (!failed) _strip(context, t, title),
      ],
    );
  }

  /// The conversion's status could not be read: something in this panel needs
  /// attention, with the re-read beside it.
  Widget _connectionWarning(BuildContext context) => RaftPanelNotice(
    key: const ValueKey('channel-conversion-connection-warning'),
    content: (context, style) => Text(
      widget.observationSettled
          ? raftText(
              context,
              "We haven't received confirmation yet. View the latest status; background checks will continue.",
            )
          : raftText(
              context,
              'Conversion status could not be confirmed. Reconnecting; the last known progress is preserved.',
            ),
      style: style,
    ),
    actions: [
      if (widget.onCheckStatus != null)
        RaftButton(
          key: const ValueKey('channel-conversion-check-status'),
          label: raftText(context, 'View latest status'),
          uiVariant: RaftButtonVariant.ghost,
          uiSize: RaftButtonSize.md,
          onPressed: widget.onCheckStatus,
        ),
    ],
  );

  Widget _failure(BuildContext context, String error) => RaftPanelNotice(
    key: const ValueKey('channel-conversion-error'),
    content: (context, style) => Text(
      failed
          ? raftFormat(
              context,
              "Couldn't finish connecting outside. {error}",
              {'error': error},
            )
          : error,
      style: style,
    ),
    actions: [
      if (failed && widget.onCancel != null)
        RaftButton(
          key: const ValueKey('channel-conversion-cancel'),
          label: raftText(context, 'Cancel connecting'),
          uiVariant: RaftButtonVariant.ghost,
          uiSize: RaftButtonSize.md,
          disabled: widget.cancelBusy || widget.retryBusy,
          onPressed: () => confirmCancel(context),
        ),
      if (failed && widget.onRetry != null)
        RaftButton(
          key: const ValueKey('channel-conversion-retry'),
          label: raftText(context, 'Retry'),
          uiVariant: RaftButtonVariant.ghost,
          uiSize: RaftButtonSize.md,
          disabled: widget.retryBusy || widget.cancelBusy,
          busy: widget.retryBusy,
          loadingLabel: raftText(context, 'Retrying conversion…'),
          onPressed: widget.onRetry,
        ),
    ],
  );

  Widget _strip(BuildContext context, RaftTokens t, String title) {
    // `ps-4 pe-2 md:ps-5 md:pe-3`: the viewport's own breakpoint, as the
    // header above it uses.
    final wide = raftBreakpointWidth(context) >= 768;
    final percent = NumberFormat.percentPattern(
      Localizations.maybeLocaleOf(context)?.toLanguageTag(),
    )..maximumFractionDigits = 0;
    // `border-b` on the wrapper of an `h-10` row: the seam is a border-box
    // edge under the 40px line, so the strip is 41px tall in all. A
    // DecoratedBox would paint it inside the 40 and sit the seam one pixel
    // high; Container insets its child by the border instead.
    return Container(
      key: const ValueKey('channel-conversion-strip'),
      decoration: BoxDecoration(
        color: t.colors['layer-canvas'],
        border: Border(bottom: BorderSide(color: t.colors['line-seam']!)),
      ),
      child: RaftPopoverAnchor(
        controller: steps,
        anchorKey: anchorKey,
        childFocusNode: viewFocus,
        // `sideOffset={4}`, `align="end"`, anchored to the strip itself.
        gap: _popoverGap,
        collisionPadding: _popoverEdge,
        alignRight: true,
        builder: (context, menu, _) => KeyedSubtree(
          key: anchorKey,
          child: LayoutBuilder(
            // `h-10` is the line's height at the system's own size. The box
            // grows with the text instead of cutting it: our rule is to
            // reflow, not to clip (AGENTS.md 文字缩放), and the announcement
            // strip beside it does the same with the same Web row.
            builder: (context, constraints) => ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _stripHeight),
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: wide ? _stripPadStartWide : _stripPadStart,
                  end: wide ? _stripPadEndWide : _stripPadEnd,
                ),
                child: Row(
                  spacing: _stripGap,
                  children: [
                    SizedBox.square(
                      dimension: _markSize,
                      child: Center(
                        child: RaftSpinner(
                          recipeSize: RaftSpinnerRecipeSize.sm,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        title,
                        key: const ValueKey('channel-conversion-strip-title'),
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: t.scale(
                          RaftTypeScale.callout,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    // `@max-[560px]:hidden`: the bar gives way in a narrow
                    // conversation, read from the strip's own width.
                    if (constraints.maxWidth > _barHidesAtOrUnder)
                      Semantics(
                        container: true,
                        label: title,
                        value: '$progress%',
                        child: SizedBox(
                          key: const ValueKey(
                            'channel-conversion-strip-progress',
                          ),
                          width: _barWidth,
                          child: RaftProgressBar(
                            value: progress.toDouble(),
                            size: RaftProgressRecipeSize.sm,
                          ),
                        ),
                      ),
                    ExcludeSemantics(
                      child: Text(
                        percent.format(progress / 100),
                        key: const ValueKey(
                          'channel-conversion-strip-percent',
                        ),
                        textAlign: TextAlign.end,
                        style: t
                            .scale(
                              RaftTypeScale.monoMeta,
                              mono: true,
                              color: t.colors['foreground-muted'],
                            )
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                    ),
                    RaftButton(
                      key: const ValueKey('channel-conversion-strip-view'),
                      focusNode: viewFocus,
                      label: raftText(context, 'View'),
                      uiVariant: RaftButtonVariant.ghost,
                      uiSize: RaftButtonSize.md,
                      onPressed: () =>
                          menu.isOpen ? menu.close() : menu.open(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        popup: SizedBox(
          key: const ValueKey('channel-conversion-popover'),
          width: _popoverWidth,
          child: RaftPopoverSurface(
            child: RaftPopoverPanel(
              title: title,
              description: raftText(
                context,
                'Existing messages, files, and members stay. A channel with '
                'a long history can take a few minutes.',
              ),
              body: [
                _ConversionSteps(
                  stage: conversionStageIndex(phase),
                  paused: widget.connectionWarning,
                ),
              ],
              actions: [
                if (widget.onCancel != null)
                  RaftButton(
                    key: const ValueKey('channel-conversion-cancel'),
                    label: raftText(context, 'Cancel connecting'),
                    uiVariant: RaftButtonVariant.standard,
                    uiSize: RaftButtonSize.md,
                    disabled: widget.cancelBusy,
                    busy: widget.cancelBusy,
                    loadingLabel: raftText(context, 'Rolling back…'),
                    onPressed: () => confirmCancel(context),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The five steps, one icon family at the 16px icon size (Kirby): done a
/// check, the current one the spinner, the ones ahead an empty circle. Not
/// raft-ui Steps, whose numbered square stickers are for a flow people walk
/// through; this is a job's steps read at a glance in a 300px popover.
class _ConversionSteps extends StatelessWidget {
  const _ConversionSteps({required this.stage, required this.paused});
  final int stage;
  final bool paused;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style = t.scale(RaftTypeScale.callout);
    return Semantics(
      container: true,
      // Web's `<ol aria-label="Steps">` with five `<li>`: the group names
      // itself and every step stays its own stop, instead of the five being
      // read as one sentence.
      explicitChildNodes: true,
      label: raftText(context, 'Steps'),
      child: Padding(
        // `mt-3` over the description, `stack-y-2` between the steps.
        padding: const EdgeInsets.only(top: _stepsTop),
        child: Column(
          key: const ValueKey('channel-conversion-stages'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _stepGap,
          children: [
            for (final (index, entry) in conversionStages.indexed)
              _step(context, t, style, index, entry),
          ],
        ),
      ),
    );
  }

  Widget _step(
    BuildContext context,
    RaftTokens t,
    TextStyle style,
    int index,
    ConversionStage entry,
  ) {
    final complete = index < stage;
    final current = !paused && index == stage;
    final label = raftText(context, current ? entry.current : entry.name);
    // `h-[1lh]`: the mark's slot is one line of the step's own text.
    final lineHeight = MediaQuery.textScalerOf(
      context,
    ).scale((style.fontSize ?? _calloutFallbackSize) * (style.height ?? 1));
    final color = complete
        ? t.colors['foreground-muted']
        : current
        ? t.colors['foreground']
        : t.colors['foreground-hint'];
    return Semantics(
      container: true,
      label: raftFormat(context, '{step}, {state}', {
        'step': label,
        'state': raftText(
          context,
          complete
              ? 'Completed step'
              : current
              ? 'Current step, in progress'
              : 'Pending step',
        ),
      }),
      excludeSemantics: true,
      child: Row(
        key: ValueKey('channel-conversion-stage-${entry.key}'),
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: _stepGap,
        children: [
          SizedBox(
            width: _markSize,
            height: lineHeight,
            child: Center(
              child: complete
                  ? RaftIcon(RaftGlyph.check, size: _markSize, color: color)
                  : current
                  ? const RaftSpinner(recipeSize: RaftSpinnerRecipeSize.sm)
                  : RaftIcon(RaftGlyph.circle, size: _markSize, color: color),
            ),
          ),
          Expanded(child: Text(label, style: style.copyWith(color: color))),
        ],
      ),
    );
  }
}
