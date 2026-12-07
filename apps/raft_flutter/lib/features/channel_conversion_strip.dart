import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:raft_ui/raft_ui.dart';

import 'channel_conversion_contract.dart';
import 'icu_message.dart';

class ChannelConversionStrip extends StatefulWidget {
  const ChannelConversionStrip({
    super.key,
    required this.job,
    required this.status,
    required this.connectionWarning,
    required this.busy,
    this.observationSettled = false,
    this.error,
    this.onCheckStatus,
    this.onRetry,
    this.onCancel,
  });

  final Map<String, dynamic> job;
  final String status;
  final bool connectionWarning, busy, observationSettled;
  final String? error;
  final VoidCallback? onCheckStatus, onRetry, onCancel;

  @override
  State<ChannelConversionStrip> createState() => _ChannelConversionStripState();
}

class _ChannelConversionStripState extends State<ChannelConversionStrip> {
  static final _oldUploadError = RegExp(
    r'attachment upload(?: records)? .*in flight|attachment uploads? .*in progress|uploads? (?:are|is) still in flight',
    caseSensitive: false,
  );
  static final _oldUploadCount = RegExp(
    r'because\s+(\d+)\s+attachment uploads?',
    caseSensitive: false,
  );

  final menu = MenuController();
  final anchor = GlobalKey();
  final focus = FocusNode();

  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final failed = widget.status == 'failed';
    final error = _displayError(context);
    final title = raftText(context, 'Connecting with people outside…');
    final phase = conversionPhase(widget.job['phase'] as String? ?? '');
    final percent = widget.status == 'pending' ? 0 : phase.percent;
    final tokens = RaftTokens.of(context);
    final calloutScale = tokens.typeSlot('callout');
    final callout = tokens.scale(calloutScale);
    final heading = tokens.scale(calloutScale, weight: FontWeight.w600);
    final percentage = NumberFormat.percentPattern(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(percent / 100);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.connectionWarning)
          _notice(
            raftText(
              context,
              widget.observationSettled
                  ? "We haven't received confirmation yet. View the latest status; background checks will continue."
                  : 'Conversion status could not be confirmed. Reconnecting; the last known progress is preserved.',
            ),
            [
              if (widget.onCheckStatus != null)
                _button(context, 'View latest status', widget.onCheckStatus),
            ],
          ),
        if (failed || (error != null && error.isNotEmpty))
          _notice(
            failed && widget.job.isNotEmpty
                ? raftFormat(
                    context,
                    "Couldn't finish connecting outside. {error}",
                    {'error': error ?? ''},
                  ).trimRight()
                : error != null && error.isNotEmpty
                ? error
                : raftText(
                    context,
                    'Failed to convert channel to joint channel',
                  ),
            [
              if (widget.onCancel != null)
                _button(context, 'Cancel connecting', widget.onCancel),
              if (widget.onRetry != null)
                _button(context, 'Retry', widget.onRetry),
            ],
          ),
        if (widget.status == 'pending' || widget.status == 'running')
          RaftPopoverAnchor(
            controller: menu,
            anchorKey: anchor,
            childFocusNode: focus,
            collisionPadding: RaftSpace.x4,
            alignRight: true,
            builder: (_, _, child) => child!,
            popup: RaftPopoverSurface(
              child: SizedBox(
                width: RaftMetrics.conversationStatusPopoverWidth,
                child: Padding(
                  padding: const EdgeInsets.all(RaftSpace.x4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: heading),
                      const SizedBox(height: RaftSpace.x1),
                      Text(
                        raftText(
                          context,
                          'Existing messages, files, and members stay. A channel with a long history can take a few minutes.',
                        ),
                        style: callout,
                      ),
                      const SizedBox(height: RaftSpace.x3),
                      for (final step in ConversionStage.values)
                        _step(context, step, phase.stage, callout),
                      if (widget.onCancel != null)
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: _button(context, 'Cancel connecting', () {
                            menu.close();
                            widget.onCancel?.call();
                          }),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            child: Container(
              key: anchor,
              decoration: BoxDecoration(
                color: tokens.ui.layerCanvas,
                border: Border(bottom: BorderSide(color: tokens.ui.lineSeam)),
              ),
              child: LayoutBuilder(
                builder: (context, size) {
                  final wideWindow = MediaQuery.sizeOf(context).width >= 768;
                  return ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: RaftMetrics.conversationStatusHeight,
                    ),
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: wideWindow ? RaftSpace.x5 : RaftSpace.x4,
                        end: wideWindow ? RaftSpace.x3 : RaftSpace.x2,
                      ),
                      child: Row(
                        spacing: RaftSpace.x2_5,
                        children: [
                          const SizedBox.square(
                            dimension: RaftMetrics.iconMd,
                            child: Center(
                              child: RaftSpinner(
                                recipeSize: RaftSpinnerRecipeSize.sm,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              title,
                              maxLines: RaftScaled.grows(context) ? null : 1,
                              overflow: TextOverflow.ellipsis,
                              style: heading,
                            ),
                          ),
                          if (size.maxWidth > 560)
                            SizedBox(
                              width:
                                  RaftMetrics.conversationStatusProgressWidth,
                              child: RaftProgressBar(
                                value: percent.toDouble(),
                                size: RaftProgressRecipeSize.sm,
                              ),
                            ),
                          Text(
                            percentage,
                            style: tokens
                                .scale(tokens.typeSlot('mono-meta'), mono: true)
                                .copyWith(
                                  color: tokens.ui.foregroundMuted,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                          RaftButton(
                            focusNode: focus,
                            label: raftText(context, 'View'),
                            uiVariant: RaftButtonVariant.ghost,
                            uiSize: RaftButtonSize.md,
                            onPressed: () =>
                                menu.isOpen ? menu.close() : menu.open(),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }

  String? _displayError(BuildContext context) {
    final error = widget.error;
    final progress = widget.job['progress'];
    final uploadFailure =
        progress is Map &&
        progress['errorCode'] == 'channel_conversion_uploads_in_flight';
    final olderUploadFailure = _oldUploadError.hasMatch(error ?? '');
    if (!uploadFailure && !olderUploadFailure) return error;

    final persistedCount = progress is Map ? progress['uploadCount'] : null;
    final olderCount = _oldUploadCount.firstMatch(error ?? '')?.group(1);
    final count = persistedCount is int && persistedCount > 0
        ? persistedCount
        : int.tryParse(olderCount ?? '') ?? 1;
    return icuText(
      context,
      '{count, plural, one {One attachment is still uploading.} other {# attachments are still uploading.}} Wait for the upload to finish or cancel it in the channel, then retry.',
      {'count': count},
    );
  }

  Widget _notice(String text, List<Widget> actions) => LayoutBuilder(
    builder: (context, size) => RaftPanelNotice(
      content: (_, style) => Text(text, style: style),
      actions: actions,
      stackActions: size.maxWidth <= 560 || RaftScaled.grows(context),
    ),
  );

  Widget _button(BuildContext context, String label, VoidCallback? onPressed) =>
      RaftButton(
        label: raftText(context, label),
        uiVariant: RaftButtonVariant.ghost,
        uiSize: RaftButtonSize.md,
        disabled: widget.busy,
        onPressed: onPressed,
      );

  Widget _step(
    BuildContext context,
    ConversionStage step,
    ConversionStage stage,
    TextStyle style,
  ) {
    final complete = step.index < stage.index;
    final current = step == stage && !widget.connectionWarning;
    final label = raftText(context, current ? step.current : step.label);
    final status = raftText(
      context,
      complete
          ? 'Completed step'
          : current
          ? 'Current step, in progress'
          : 'Pending step',
    );
    final ui = RaftTokens.of(context).ui;
    final color = complete
        ? ui.foregroundMuted
        : current
        ? ui.foreground
        : ui.foregroundHint;
    return Padding(
      padding: const EdgeInsets.only(bottom: RaftSpace.x2),
      child: Semantics(
        label: raftFormat(context, '{step}, {state}', {
          'step': label,
          'state': status,
        }),
        excludeSemantics: true,
        child: Row(
          spacing: RaftSpace.x2,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (current)
              const SizedBox.square(
                dimension: RaftMetrics.iconMd,
                child: RaftSpinner(),
              )
            else
              RaftIcon(
                complete ? RaftGlyph.check : RaftGlyph.circle,
                size: RaftMetrics.iconMd,
                color: color,
              ),
            Expanded(
              child: Text(label, style: style.copyWith(color: color)),
            ),
          ],
        ),
      ),
    );
  }
}
