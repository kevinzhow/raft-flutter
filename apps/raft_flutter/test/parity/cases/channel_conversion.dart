import 'package:flutter/material.dart';
import 'package:raft_flutter/features/channel_conversion_strip.dart';
import 'package:raft_ui/raft_ui.dart';

import '../parity_harness.dart';

final Map<String, ParityCase> channelConversionCases = {
  for (final state in const [
    'running',
    'running.dark',
    'phone',
    'phone-360',
    'long-name-zh',
    'complete',
    'failed',
  ])
    'components.channel.conversion-strip.$state': ParityCase(
      widgets: const ['raft_flutter:ChannelConversionStrip'],
      notes: 'Published Web 1.45 channel conversion component fixture.',
      build: (ctx) => Builder(
        builder: (context) => Localizations.override(
          context: context,
          locale: state == 'long-name-zh' ? const Locale('zh', 'CN') : null,
          child: RaftInteractionScope(
            interaction: switch (state) {
              'phone' ||
              'phone-360' ||
              'long-name-zh' => RaftInteraction.touchMode,
              _ => RaftInteraction.pointerMode,
            },
            child: Material(
              type: MaterialType.transparency,
              child: _conversionFrame(ctx, state),
            ),
          ),
        ),
      ),
    ),
};

Widget _conversionFrame(ParityContext ctx, String state) => Builder(
  builder: (context) {
    final tokens = RaftTokens.of(context);
    final inset = ctx.width >= 768 ? 20.0 : 16.0;
    final failed = state == 'failed';
    final error = failed
        ? "Verifying history found 3 messages that didn't copy."
        : null;
    final name = state == 'long-name-zh'
        ? '产品设计与工程协作讨论频道-二零二六年第四季度跨团队发布计划'
        : 'launch-week';
    final callout = tokens
        .scale(tokens.typeSlot('callout'))
        .copyWith(color: tokens.ui.foregroundMuted);
    return ctx.frame(
      width: ctx.width,
      height: 360,
      padding: EdgeInsets.zero,
      background: tokens.ui.layerCanvas,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: BorderDirectional(end: BorderSide(color: tokens.ui.lineSeam)),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: 1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 48,
                padding: EdgeInsetsDirectional.only(start: inset, end: 8),
                alignment: AlignmentDirectional.centerStart,
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: tokens.ui.lineSeam)),
                ),
                child: Text(
                  '#$name',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tokens.scale(
                    tokens.typeSlot('headline'),
                    weight: FontWeight.bold,
                  ),
                ),
              ),
              ChannelConversionStrip(
                job: {
                  'id': 'visual-job',
                  'status': failed ? 'failed' : 'running',
                  'phase': state == 'complete'
                      ? 'done'
                      : 'move_parent_messages',
                  'progress': <String, dynamic>{},
                  'error': error,
                  'canCancel': true,
                },
                status: failed ? 'failed' : 'running',
                connectionWarning: false,
                busy: false,
                error: error,
                onCancel: () {},
                onRetry: () {},
              ),
              const Spacer(),
              Padding(
                padding: EdgeInsets.fromLTRB(inset, 0, inset, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    Text(
                      'Mira: Shipping the beta on Thursday.',
                      style: callout,
                    ),
                    Text('Wug: The release notes are drafted.', style: callout),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  },
);
