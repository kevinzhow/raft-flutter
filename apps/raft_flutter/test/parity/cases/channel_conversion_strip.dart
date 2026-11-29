// components.channel.conversion-strip.* — the 7 official Web v1.33.1 cases for
// the strip above a channel's timeline while the channel is being connected
// with people outside.
//
// Mirrors the React fixture host packages/web/visual-testing/
// ChannelConversionStripCases.tsx at v1.33.1-source.1 (da842d091): the captured
// element is a 360px-tall conversation column of the case's width with a
// stand-in 48px channel header above the strip and two message lines under it.
// Only the strip is product UI (raft_flutter ChannelConversionStrip); the
// column, header and message lines are fixture chrome and are built here with
// the same box model the Tailwind classes compile to.
//
// The fixture's own controller (`conversionFor`) is reproduced verbatim: the
// job is `running` (phase `move_parent_messages`, 45%) except `.complete`
// (phase `done`, 100%) and `.failed` (status `failed` with the server's
// wording), `retry` and `cancel` are always offered, `checkStatus` never is,
// and no busy/pending/warning flag is set.
import 'package:flutter/material.dart';
import 'package:raft_flutter/features/channel_conversion_strip.dart';
import 'package:raft_ui/raft_ui.dart';

import '../../fallback_text_style.dart';
import '../parity_harness.dart';

const _caseIds = [
  'components.channel.conversion-strip.running',
  'components.channel.conversion-strip.running.dark',
  'components.channel.conversion-strip.phone',
  'components.channel.conversion-strip.phone-360',
  'components.channel.conversion-strip.long-name-zh',
  'components.channel.conversion-strip.complete',
  'components.channel.conversion-strip.failed',
];

/// `LONG_ZH_NAME` in the React fixture.
const _longZhName = '产品设计与工程协作讨论频道-二零二六年第四季度跨团队发布计划';

/// The failure `conversionFor` puts on the job and in `error`.
const _failure = "Verifying history found 3 messages that didn't copy.";

/// `h-[360px]`: the conversation column the case captures.
const _columnHeight = 360.0;

/// `h-12`: the stand-in channel header.
const _headerHeight = 48.0;

/// `ps-4 pe-2 md:ps-5` on the header, `px-4 pb-4 md:px-5` on the messages.
const _padNarrow = 16.0, _padWide = 20.0, _headerPadEnd = 8.0;

/// `gap-3` between the two message lines, `pb-4` under them.
const _messageGap = 12.0, _messagesPadBottom = 16.0;

const _messageLines = [
  'Mira: Shipping the beta on Thursday.',
  'Wug: The release notes are drafted.',
];

ParityCase _stripCase(String id) {
  final failed = id.endsWith('.failed');
  final zh = id.endsWith('.long-name-zh');
  final channelName = zh ? _longZhName : 'launch-week';
  final job = <String, dynamic>{
    'id': 'visual-job',
    'status': failed ? 'failed' : 'running',
    'phase': id.endsWith('.complete') ? 'done' : 'move_parent_messages',
    'progress': const <String, dynamic>{},
    'error': failed ? _failure : null,
    'canCancel': true,
  };
  return ParityCase(
    // The Web element bounds are fractional CSS pixels; enclose them in whole
    // CSS pixels before density, as the other official element crops do.
    encloseElementCrop: true,
    // What this case really renders, so the coverage report credits nothing
    // the case never builds: a failure is a notice with no strip, and the bar
    // gives way under a 560px conversation.
    widgets: [
      'raft_flutter:ChannelConversionStrip',
      'raft_ui:RaftButton',
      if (id.endsWith('.failed'))
        'raft_ui:RaftPanelNotice'
      else ...[
        'raft_ui:RaftSpinner',
        if (!id.contains('.phone') && !id.contains('.long-name-zh'))
          'raft_ui:RaftProgressBar',
      ],
    ],
    build: (ctx) {
      // `md:` is Tailwind's viewport breakpoint (768px), the same one the
      // strip's own `md:ps-5 md:pe-3` reads, so it follows the case viewport
      // and not the column's width.
      final wide = ctx.width >= 768;
      final pad = wide ? _padWide : _padNarrow;
      return Material(
        type: MaterialType.transparency,
        child: Builder(
          builder: (context) {
            final t = RaftTokens.of(context);
            final ui = t.ui;
            final column = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // `flex h-12 shrink-0 items-center border-b border-line-seam
                // ps-4 pe-2 md:ps-5` with `<span class="min-w-0 truncate
                // text-headline font-bold">#{channelName}</span>`.
                Container(
                  height: _headerHeight,
                  decoration: BoxDecoration(
                    border: BorderDirectional(
                      bottom: BorderSide(color: ui.lineSeam),
                    ),
                  ),
                  padding: const EdgeInsetsDirectional.only(
                    end: _headerPadEnd,
                  ).add(EdgeInsetsDirectional.only(start: pad)),
                  alignment: AlignmentDirectional.centerStart,
                  child: RaftCssText(
                    '#$channelName',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: t.scale(
                      RaftTypeScale.headline,
                      weight: FontWeight.w700,
                      color: ui.foreground,
                    ),
                  ),
                ),
                ChannelConversionStrip(
                  channelName: channelName,
                  job: job,
                  error: failed ? _failure : null,
                  onRetry: () {},
                  onCancel: () async {},
                ),
                // `flex min-h-0 flex-1 flex-col justify-end gap-3 px-4 pb-4
                // text-callout text-foreground-muted md:px-5`.
                Expanded(
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      pad,
                      0,
                      pad,
                      _messagesPadBottom,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: _messageGap,
                      children: [
                        for (final line in _messageLines)
                          RaftCssText(
                            line,
                            style: t.scale(
                              RaftTypeScale.callout,
                              color: ui.foregroundMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
            // `<div data-visual-case=… class="flex h-[360px] flex-col border-e
            // border-line-seam bg-layer-canvas" style={{width}}>`. Tailwind's
            // preflight is `border-box`, so the 1px inline-end seam sits inside
            // the case width, which is also the viewport width in all 7 cases.
            return ctx.frame(
              width: ctx.width,
              height: _columnHeight,
              padding: EdgeInsets.zero,
              background: ui.layerCanvas,
              child: SizedBox(
                width: ctx.width,
                height: _columnHeight,
                child: Container(
                  decoration: BoxDecoration(
                    border: BorderDirectional(
                      end: BorderSide(color: ui.lineSeam),
                    ),
                  ),
                  // The case carries `props.lang: 'zh-CN'`, which the harness
                  // reads from `displayLanguage` only, so the locale is
                  // overridden here rather than on the shared app.
                  child: zh
                      ? Localizations.override(
                          context: context,
                          locale: const Locale('zh', 'CN'),
                          child: column,
                        )
                      : column,
                ),
              ),
            );
          },
        ),
      );
    },
    // sharedCases.json declares no `capture.interactions` for these 7 ids
    // (the fixture's comment about clicking View and Cancel is stale), so the
    // resting strip is the whole case.
    interact: (tester, ctx) async => expectNoFallbackTextStyle(ctx.id),
  );
}

final Map<String, ParityCase> channelConversionStripCases = {
  for (final id in _caseIds) id: _stripCase(id),
};
