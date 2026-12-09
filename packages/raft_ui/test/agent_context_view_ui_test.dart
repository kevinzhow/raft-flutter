import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

const _sampleView = OpenAgentContextView(
  agentId: 'agent-kirby',
  messageId: 'msg-1',
  agentName: 'Kirby',
  content: "Started the new-version page; I'll post screenshots when it's up.",
  createdAt: '2026-11-05T10:44:00.000Z',
  channelLabel: 'proj-web',
);

const _sampleStatus = AgentContextViewStatusAvailable(
  runtime: 'claude',
  computer: AgentContextViewNamed(id: 'comp-1', name: 'kirby-mbp'),
  computerOwner: AgentContextViewNamed(id: 'owner-1', name: 'Owner'),
  retainedSince: '2026-10-06T00:00:00.000Z',
  retentionDays: 30,
);

final _sampleDelivery = [
  'New messages received:',
  '',
  '[target=#proj-web msg=3f2a91c0 time=2026-11-05 10:41:00Z type=human] @qizhi-wang: can you make the **View Context** panel easier to read?',
  '  │ Docs: https://raft-design.botiverse.build/components/code-block',
  '[target=#proj-web msg=5b1c22d0 time=2026-11-05 10:43:00Z type=human frames=1] @mira: +1, the tool calls are the hardest part to scan',
  '  │ Mock attached.',
  '[raft about who=@mira by=self]',
  '│ Designs the agent panels',
  '[raft attachment id=ab12cd34]',
  '│ context-panel.png',
  'Download: raft attachment view --id ab12cd34 --output <path>',
  '[raft task ref=#proj-web:#42 status=todo]',
  '',
  '[Raft inbox notice:',
  'Inbox update: 2 messages pending your read across all conversations; 1 changed target',
  '#proj-web  pending: 2 messages · latest sender @mira · latest msg=5b1c22d0',
  '  latest @mira: "+1, the tool calls are the hardest part to scan" (preview; still unread, full text: raft message read --target "#proj-web" --unread)',
  ']',
  '',
  '[Raft task notice: 1 task is waiting on you.',
  '#proj-web:#42 [todo] View Context timeline — newly yours (assigned by @qizhi-wang)',
  'No change → no reply needed.]',
].join('\n');

AgentContextView _sampleContext({
  AgentContextViewVerification? verification,
  AgentContextViewTrigger? trigger = const AgentContextViewTrigger(
    messageIndex: 8,
    partIndex: 1,
    toolUseId: 'toolu_01Send',
  ),
  bool includeTrigger = true,
  AgentContextViewSourceKind sourceKind = AgentContextViewSourceKind.native,
  bool compacted = false,
  Map<DiagnosticRedactionKind, int> redactions = const {},
}) {
  return AgentContextView(
    runtime: 'claude',
    model: 'claude-opus-4-5',
    sessionId: 'visual-session',
    requestAt: '2026-11-05T10:43:58.000Z',
    messageId: _sampleView.messageId,
    tokens: const AgentContextViewTokens(
      input: 2118,
      cacheRead: 182184,
      total: 184302,
    ),
    system: const [
      AgentContextViewSystemBlock(
        text: 'You are Kirby.\n\n## Rules\n- Compose from raft-ui first.',
      ),
    ],
    tools: const [
      AgentContextViewTool(
        name: 'Agent',
        description: 'Launch a sub-agent for a task.',
        inputSchema: {'type': 'object'},
      ),
      AgentContextViewTool(
        name: 'Bash',
        description: 'Run a command.',
        inputSchema: null,
      ),
    ],
    messages: [
      const AgentContextViewMessage(
        role: AgentContextViewMessageRole.system,
        parts: [
          AgentContextViewTextPart(
            '# Environment update\n- Primary directory: `/home/ubuntu/.raft/agents/06608b1a/slock-ro` and **AGENTS.md**.',
          ),
        ],
      ),
      AgentContextViewMessage(
        role: AgentContextViewMessageRole.user,
        parts: [AgentContextViewTextPart(_sampleDelivery)],
      ),
      const AgentContextViewMessage(
        role: AgentContextViewMessageRole.assistant,
        parts: [
          AgentContextViewThinkingPart(null),
          AgentContextViewTextPart(
            'Starting a sub-agent for the new-version page.',
          ),
          AgentContextViewToolUsePart(
            toolName: 'Agent',
            toolUseId: 'toolu_01Agent',
            input: {
              'description': 'Slock web new-version page',
              'subagent_type': 'general-purpose',
            },
          ),
        ],
      ),
      const AgentContextViewMessage(
        role: AgentContextViewMessageRole.user,
        parts: [
          AgentContextViewToolResultPart(
            toolName: null,
            toolUseId: 'toolu_01Agent',
            output: 'Async agent launched successfully.\nagentId: a1b2c3d4',
            isError: false,
          ),
        ],
      ),
      const AgentContextViewMessage(
        role: AgentContextViewMessageRole.assistant,
        parts: [
          AgentContextViewToolUsePart(
            toolName: 'Bash',
            toolUseId: 'toolu_01Test',
            input: {
              'command': 'vitest run tests/agentContextView.behavior.test.tsx',
              'description': 'Run the View Context tests',
            },
          ),
        ],
      ),
      AgentContextViewMessage(
        role: AgentContextViewMessageRole.user,
        parts: [
          AgentContextViewToolResultPart(
            toolName: 'Bash',
            toolUseId: 'toolu_01Test',
            output: List.generate(
              20,
              (i) => i == 19 ? 'Tests 1 failed | 72 passed' : 'ok case $i',
            ).join('\n'),
            isError: true,
          ),
        ],
      ),
      const AgentContextViewMessage(
        role: AgentContextViewMessageRole.assistant,
        parts: [
          AgentContextViewToolUsePart(
            toolName: 'Edit',
            toolUseId: 'toolu_01Edit',
            input: {
              'file_path': 'packages/web/AgentContextViewText.tsx',
              'edits': [
                {'old_string': 'a', 'new_string': 'b'},
              ],
            },
          ),
        ],
      ),
      const AgentContextViewMessage(
        role: AgentContextViewMessageRole.user,
        parts: [
          AgentContextViewToolResultPart(
            toolName: 'Edit',
            toolUseId: 'toolu_01Edit',
            output: 'The file has been updated.',
            isError: false,
          ),
        ],
      ),
      const AgentContextViewMessage(
        role: AgentContextViewMessageRole.assistant,
        parts: [
          AgentContextViewTextPart('Posting the update.'),
          AgentContextViewToolUsePart(
            toolName: 'Bash',
            toolUseId: 'toolu_01Send',
            input: {
              'command': "raft message send --channel '#proj-web' \"Started the new-version page; I'll post screenshots when it's up.\"",
            },
          ),
        ],
      ),
    ],
    compaction: compacted
        ? const AgentContextViewCompacted(summary: null)
        : const AgentContextViewNoCompaction(),
    trigger: includeTrigger ? trigger : null,
    redactions: redactions,
    source: AgentContextViewSource(
      kind: sourceKind,
      format: 'claude-jsonl',
      version: '2.1.304',
    ),
    verification: verification,
  );
}

class _AnyLocaleMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _AnyLocaleMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      DefaultMaterialLocalizations.load(const Locale('en'));

  @override
  bool shouldReload(_AnyLocaleMaterialLocalizationsDelegate old) => false;
}

Widget _host(
  Widget child, {
  WidgetTester? tester,
  double width = 440,
  double height = 900,
  bool dark = false,
  Locale locale = const Locale('en'),
}) {
  if (tester != null) {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }
  return MaterialApp(
    theme: raftTheme(dark: dark),
    home: Builder(
      builder: (context) => Localizations.override(
        context: context,
        locale: locale,
        delegates: const [_AnyLocaleMaterialLocalizationsDelegate()],
        child: RaftInteractionScope(
          interaction: RaftInteraction.pointerMode,
          child: Scaffold(
            body: SizedBox(width: width, height: height, child: child),
          ),
        ),
      ),
    ),
  );
}

Future<void> _loadBrutalFonts() async {
  for (final (family, file) in const [
    ('packages/raft_ui/SpaceGrotesk', 'SpaceGrotesk.ttf'),
    ('packages/raft_ui/SpaceMono', 'SpaceMono.ttf'),
  ]) {
    ByteData data;
    try {
      data = await rootBundle.load('packages/raft_ui/assets/fonts/$file');
    } on FlutterError {
      data = await rootBundle.load('assets/fonts/$file');
    }
    await (FontLoader(family)..addFont(Future.value(data))).load();
  }
}

void main() {
  testWidgets('sent message metadata fits the phone header when possible', (
    tester,
  ) async {
    await tester.runAsync(_loadBrutalFonts);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
    for (final (name, time, locale) in [
      ('Kirby', 'Yesterday 11:59 PM', const Locale('en')),
      ('柯比', '2025年12月31日 23:59', const Locale('zh')),
      ('研究分析智能体助手', '23:59', const Locale('zh')),
    ]) {
      await tester.pumpWidget(
        _host(
          Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 311,
              child: RaftAgentContextViewSendStep(
                call: const AgentContextViewToolUsePart(
                  toolName: 'Bash',
                  toolUseId: 'send',
                  input: {'command': 'raft message send'},
                ),
                step: 1,
                index: 1,
                sent: const AgentContextViewSentMessage(
                  content: 'Sent message preview',
                  createdAt: '2025-12-31T23:59:00Z',
                ),
                agentName: name,
                agentAvatarUrl: null,
                open: false,
                onToggle: () {},
                inputOpen: false,
                onToggleInput: () {},
                formatMessageTime: (_) => time,
              ),
            ),
          ),
          tester: tester,
          width: 390,
          height: 844,
          locale: locale,
        ),
      );
      final sender = tester.renderObject<RenderParagraph>(find.text(name));
      final timestamp = tester.renderObject<RenderParagraph>(find.text(time));
      expect((sender.parent! as RenderFlex).size.width, 220);
      expect(sender.didExceedMaxLines, isFalse, reason: name);
      expect(timestamp.didExceedMaxLines, isFalse, reason: time);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('the Korean conjunction matches the web list', (t) async {
    await t.pumpWidget(
      Localizations(
        locale: const Locale('ko'),
        delegates: const [DefaultWidgetsLocalizations.delegate],
        child: Builder(
          builder: (context) {
            expect(
              agentContextViewFormatList(context, ['North', 'West']),
              'North 및 West',
            );
            expect(
              agentContextViewFormatList(context, ['North', 'West', 'East']),
              'North, West 및 East',
            );
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  });

  testWidgets('loading state shows PanelNotice spinner and skeletons', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const RaftAgentContextViewBody(
          view: _sampleView,
          statusEntry: AgentContextViewStatusEntryLoading(),
          answer: AgentContextViewAnswerLoading(),
          autoScrollToTrigger: false,
        ),
      ),
    );
    expect(
      find.byKey(const ValueKey('agent-context-view-loading')),
      findsOneWidget,
    );
    expect(find.text('Loading…'), findsOneWidget);
    expect(find.byType(RaftSpinner), findsOneWidget);
    expect(find.byType(RaftSkeleton), findsWidgets);
    expect(
      find.byKey(const ValueKey('agent-context-view-message')),
      findsOneWidget,
    );
  });

  testWidgets('empty states render canonical RaftProductEmptyState', (
    tester,
  ) async {
    for (final (reason, expectedTitle) in [
      (
        AgentContextViewStatusReason.unsupportedRuntime,
        'Not available for this runtime',
      ),
      (AgentContextViewStatusReason.noSession, 'No session record yet'),
      (AgentContextViewStatusReason.noComputer, 'Not on a computer'),
    ]) {
      await tester.pumpWidget(
        _host(
          RaftAgentContextViewBody(
            view: _sampleView,
            statusEntry: AgentContextViewStatusEntryLoaded(
              AgentContextViewStatusUnavailable(
                runtime: 'claude',
                computer: null,
                computerOwner: null,
                retainedSince: null,
                retentionDays: 30,
                reason: reason,
              ),
            ),
            answer: null,
            autoScrollToTrigger: false,
          ),
        ),
      );
      expect(find.byType(RaftProductEmptyState), findsOneWidget);
      expect(find.text(expectedTitle), findsOneWidget);
    }
  });

  testWidgets(
    'newer_session_format banner shows Open computer button when callback provided',
    (tester) async {
      var opened = false;
      await tester.pumpWidget(
        _host(
          RaftAgentContextViewBody(
            view: _sampleView,
            statusEntry: const AgentContextViewStatusEntryLoaded(_sampleStatus),
            answer: const AgentContextViewAnswerFailed(
              reason: AgentContextViewFailureReason.newerSessionFormat,
              computer: AgentContextViewNamed(id: 'comp-1', name: 'kirby-mbp'),
            ),
            onOpenComputer: () => opened = true,
            autoScrollToTrigger: false,
          ),
        ),
      );
      expect(
        find.text('Update Raft on kirby-mbp to show this session.'),
        findsOneWidget,
      );
      final btn = find.byKey(
        const ValueKey('agent-context-view-open-computer'),
      );
      expect(btn, findsOneWidget);
      await tester.tap(btn);
      expect(opened, isTrue);
    },
  );

  testWidgets('retryable offline banner invokes onRetry', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      _host(
        RaftAgentContextViewBody(
          view: _sampleView,
          statusEntry: const AgentContextViewStatusEntryLoaded(_sampleStatus),
          answer: const AgentContextViewAnswerFailed(
            reason: AgentContextViewFailureReason.offline,
            computer: AgentContextViewNamed(id: 'comp-1', name: 'kirby-mbp'),
          ),
          onRetry: () => retried = true,
          autoScrollToTrigger: false,
        ),
      ),
    );
    expect(find.textContaining('kirby-mbp is offline'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('agent-context-view-retry')));
    expect(retried, isTrue);
  });

  testWidgets(
    'panel notices for count_matched, unverified, and missing trigger',
    (tester) async {
      final ctxCount = _sampleContext(
        verification: AgentContextViewVerification.countMatched,
      );
      await tester.pumpWidget(
        _host(
          RaftAgentContextViewBody(
            view: _sampleView,
            statusEntry: const AgentContextViewStatusEntryLoaded(_sampleStatus),
            answer: AgentContextViewAnswerOk(context: ctxCount, raw: '{}'),
            autoScrollToTrigger: false,
          ),
        ),
      );
      expect(
        find.byKey(const ValueKey('agent-context-view-count-matched')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('agent-context-view-unverified')),
        findsNothing,
      );

      // Captured + trigger == null should only show triggerNotFound, not duplicate unverified.
      final ctxCapturedNoTrigger = _sampleContext(
        verification: null,
        includeTrigger: false,
        sourceKind: AgentContextViewSourceKind.captured,
      );
      await tester.pumpWidget(
        _host(
          RaftAgentContextViewBody(
            view: _sampleView,
            statusEntry: const AgentContextViewStatusEntryLoaded(_sampleStatus),
            answer: AgentContextViewAnswerOk(
              context: ctxCapturedNoTrigger,
              raw: '{}',
            ),
            autoScrollToTrigger: false,
          ),
        ),
      );
      expect(
        find.byKey(const ValueKey('agent-context-view-no-trigger')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('agent-context-view-unverified')),
        findsNothing,
      );
    },
  );

  testWidgets('VerifiedMark opens popover on tap and explains source kind', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const Align(
          alignment: Alignment.topLeft,
          child: RaftAgentContextViewVerifiedMark(
            source: AgentContextViewSourceKind.native,
          ),
        ),
      ),
    );
    expect(find.text('Verified'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('agent-context-view-verified')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('agent-context-view-verified-card')),
      findsOneWidget,
    );
    expect(
      find.text(
        "Rebuilt from the agent's own session and checked against what the model received.",
      ),
      findsOneWidget,
    );
  });

  testWidgets('PhoneHeader renders back, title, verified mark, and copy raw', (
    tester,
  ) async {
    var backed = false;
    var copiedRaw = false;
    await tester.pumpWidget(
      _host(
        tester: tester,
        width: 390,
        Align(
          alignment: Alignment.topCenter,
          child: RaftAgentContextViewPhoneHeader(
            view: _sampleView,
            verifiedSource: AgentContextViewSourceKind.captured,
            onBack: () => backed = true,
            onCopyRaw: () => copiedRaw = true,
          ),
        ),
      ),
    );
    expect(find.text('Context'), findsOneWidget);
    expect(find.text('Verified'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('agent-context-view-back')));
    expect(backed, isTrue);
    await tester.tap(find.byKey(const ValueKey('agent-context-view-copy-raw')));
    expect(copiedRaw, isTrue);
  });

  testWidgets(
    'content renders facts, badges, collapsible System & Tools, steps, send step, and Raft notices',
    (tester) async {
      final ctx = _sampleContext(
        compacted: true,
        redactions: const {DiagnosticRedactionKind.bearer: 2},
      );
      await tester.pumpWidget(
        _host(
          tester: tester,
          height: 3000,
          RaftAgentContextViewBody(
            view: _sampleView,
            statusEntry: const AgentContextViewStatusEntryLoaded(_sampleStatus),
            answer: AgentContextViewAnswerOk(context: ctx, raw: '{}'),
            autoScrollToTrigger: false,
          ),
        ),
      );
      expect(find.text('Claude Code'), findsOneWidget);
      expect(find.text('claude-opus-4-5'), findsOneWidget);
      expect(find.text('184,302 (182,184 from cache)'), findsOneWidget);
      expect(find.text('kirby-mbp · claude-jsonl 2.1.304'), findsOneWidget);
      expect(find.text('Compacted'), findsOneWidget);
      expect(find.text('2 redacted · 2 bearer token'), findsOneWidget);

      // Expand System prompt & Tools sections.
      await tester.tap(
        find.byKey(const ValueKey('agent-context-view-system-toggle')),
      );
      await tester.pump();
      expect(find.text('system[0]'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('agent-context-view-tools-toggle')),
      );
      await tester.pump();
      expect(find.text('Agent'), findsOneWidget);

      // Raft delivery header + attached frames.
      expect(find.text('Raft delivered 4 notices'), findsOneWidget);
      expect(find.text('Designs the agent panels'), findsOneWidget);
      expect(find.text('context-panel.png (id:ab12cd34)'), findsOneWidget);

      // Hidden thinking badge + Send step + Show/Hide command toggle.
      expect(find.text('Thinking · hidden'), findsOneWidget);
      expect(find.text('Step 4 · Sent this message'), findsOneWidget);
      expect(find.text('Show command'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('agent-context-view-show-command')),
      );
      await tester.pump();
      expect(find.text('Hide command'), findsOneWidget);
    },
  );

  testWidgets(
    'toolbar switches to compact segments on narrow width & filters/searches',
    (tester) async {
      final ctx = _sampleContext();
      await tester.pumpWidget(
        _host(
          tester: tester,
          width: 440,
          height: 2400,
          RaftAgentContextViewBody(
            view: _sampleView,
            statusEntry: const AgentContextViewStatusEntryLoaded(_sampleStatus),
            answer: AgentContextViewAnswerOk(context: ctx, raw: '{}'),
            autoScrollToTrigger: false,
          ),
        ),
      );

      // At 440px width, segmented control uses compact mode (labels hidden, counts visible).
      final segmented = tester
          .widget<RaftSegmentedControl<AgentContextViewFilter>>(
            find.byKey(const ValueKey('agent-context-view-filter')),
          );
      expect(segmented.compact, isTrue);

      // Search for a term hidden inside a collapsed tool result and verify it unfolds!
      await tester.enterText(
        find.byKey(const ValueKey('agent-context-view-search')),
        'a1b2c3d4',
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('1 of 1'), findsOneWidget);
      expect(find.textContaining('a1b2c3d4'), findsWidgets);

      // Clear search.
      await tester.tap(
        find.byKey(const ValueKey('agent-context-view-search-clear')),
      );
      await tester.pump();
      expect(find.text('1 of 1'), findsNothing);

      // Switch filter to Tool calls.
      await tester.tap(
        find.byKey(const ValueKey('agent-context-view-filter-tools')),
      );
      await tester.pump();
      expect(find.text('Raft delivered 4 notices'), findsNothing);
    },
  );

  testWidgets('toolbar uses full labeled segments on wide layout (1800px)', (
    tester,
  ) async {
    final ctx = _sampleContext();
    await tester.pumpWidget(
      _host(
        tester: tester,
        width: 1800,
        height: 1200,
        RaftAgentContextViewBody(
          view: _sampleView,
          statusEntry: const AgentContextViewStatusEntryLoaded(_sampleStatus),
          answer: AgentContextViewAnswerOk(context: ctx, raw: '{}'),
          autoScrollToTrigger: false,
        ),
      ),
    );
    final segmented = tester
        .widget<RaftSegmentedControl<AgentContextViewFilter>>(
          find.byKey(const ValueKey('agent-context-view-filter')),
        );
    expect(segmented.compact, isFalse);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Conversation'), findsOneWidget);
    expect(find.text('Raft notices'), findsOneWidget);
    expect(find.text('Tool calls'), findsOneWidget);
  });

  testWidgets(
    'ViewedBy renders human, you, former member, and non-ok outcome',
    (tester) async {
      await tester.pumpWidget(
        _host(
          const RaftAgentContextViewViewedBy(
            currentUserId: 'u1',
            views: [
              AgentContextViewRecord(
                viewer: AgentContextViewNamed(id: 'u1', name: 'Alice'),
                at: '2026-11-05T10:50:00.000Z',
                outcome: AgentContextViewOutcome.ok,
              ),
              AgentContextViewRecord(
                viewer: null,
                at: '2026-11-05T10:45:00.000Z',
                outcome: AgentContextViewOutcome.expired,
              ),
            ],
          ),
        ),
      );
      expect(find.text('Viewed by'), findsOneWidget);
      expect(
        find.textContaining('Alice · you', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('Former member', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Timed out'), findsOneWidget);
    },
  );

  testWidgets(
    'Markdown subset renders external link host & invokes onOpenUrl',
    (tester) async {
      String? openedUrl;
      await tester.pumpWidget(
        _host(
          RaftAgentContextViewMarkdown(
            source: 'See [Docs](https://raft-design.botiverse.build/guide) and https://example.com/a',
            onOpenUrl: (url) => openedUrl = url,
          ),
        ),
      );
      expect(
        find.textContaining('raft-design.botiverse.build', findRichText: true),
        findsOneWidget,
      );
      final richText = tester.widget<RichText>(find.byType(RichText).first);
      final rootSpan = richText.text as TextSpan;
      TapGestureRecognizer? linkRecognizer;
      rootSpan.visitChildren((span) {
        if (span is TextSpan && span.recognizer is TapGestureRecognizer) {
          linkRecognizer = span.recognizer! as TapGestureRecognizer;
          return false;
        }
        return true;
      });
      expect(linkRecognizer, isNotNull);
      linkRecognizer!.onTap?.call();
      expect(openedUrl, 'https://raft-design.botiverse.build/guide');
    },
  );

  testWidgets(
    'Chinese localization renders disambiguated labels and ICU plurals',
    (tester) async {
      final ctx = _sampleContext(
        verification: AgentContextViewVerification.verified,
      );
      await tester.pumpWidget(
        _host(
          tester: tester,
          width: 1200,
          height: 1600,
          locale: const Locale('zh', 'CN'),
          Column(
            children: [
              RaftAgentContextViewPhoneHeader(
                view: _sampleView,
                verifiedSource: AgentContextViewSourceKind.native,
                onBack: () {},
              ),
              Expanded(
                child: RaftAgentContextViewBody(
                  view: _sampleView,
                  statusEntry: const AgentContextViewStatusEntryLoaded(
                    _sampleStatus,
                  ),
                  answer: AgentContextViewAnswerOk(context: ctx, raw: '{}'),
                  autoScrollToTrigger: false,
                ),
              ),
            ],
          ),
        ),
      );
      expect(find.text('已核对'), findsOneWidget);
      expect(find.text('全部'), findsOneWidget);
      expect(find.text('对话'), findsOneWidget);
      expect(find.text('Raft 通知'), findsOneWidget);
      expect(find.text('工具调用'), findsOneWidget);
      expect(find.text('系统提示词'), findsOneWidget);
      expect(find.text('Raft 送来 4 条通知'), findsOneWidget);
    },
  );

  testWidgets('ViewedBy renders unknown outcome row without an outcome badge', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const RaftAgentContextViewViewedBy(
          currentUserId: 'u1',
          views: [
            AgentContextViewRecord(
              viewer: AgentContextViewNamed(id: 'u2', name: 'Bob'),
              at: '2026-11-05T10:50:00.000Z',
              outcome: AgentContextViewOutcome.unknown,
            ),
          ],
        ),
      ),
    );
    expect(find.textContaining('Bob', findRichText: true), findsOneWidget);
    expect(find.text("Couldn't read"), findsNothing);
    expect(find.text('Cancelled'), findsNothing);
  });

  testWidgets(
    'Markdown link remains tappable when search highlights match inside link text',
    (tester) async {
      String? openedUrl;
      await tester.pumpWidget(
        _host(
          RaftAgentContextViewMarkdown(
            source: 'See [Release Notes](https://example.com/notes) now',
            search: AgentContextViewPartSearch(
              pattern: agentContextViewSearchPattern('Release')!,
              hit: 0,
            ),
            onOpenUrl: (url) => openedUrl = url,
          ),
        ),
      );
      await tester.tap(find.text('Release'));
      await tester.pump();
      expect(openedUrl, 'https://example.com/notes');
    },
  );

  testWidgets(
    'Notice inbox Target field renders 会话 in zh-CN and delivery header/dividers match Web geometry',
    (tester) async {
      final delivery = parseRaftDelivery(_sampleDelivery)!;
      var openSegment = -1;
      await tester.pumpWidget(
        _host(
          tester: tester,
          width: 440,
          height: 1200,
          locale: const Locale('zh', 'CN'),
          StatefulBuilder(
            builder: (context, setState) => RaftAgentContextViewRaftNotice(
              text: _sampleDelivery,
              delivery: delivery,
              isOpen: (i) => i == openSegment,
              onToggle: (i) =>
                  setState(() => openSegment = openSegment == i ? -1 : i),
            ),
          ),
        ),
      );

      // V-3: delivery header uses 16/24 scale + 16px vertical padding + 1px border = 41dp.
      final headerBox = tester.getSize(
        find.byKey(const ValueKey('agent-context-view-delivery-header')),
      );
      expect(headerBox.height, closeTo(41.0, 0.5));

      // Expand the inbox notice segment and verify Target field label is '会话'.
      final inboxIdx = delivery.segments.indexWhere(
        (s) => s is RaftInboxNoticeSegment,
      );
      await tester.tap(
        find.byKey(ValueKey('agent-context-view-notice-toggle-$inboxIdx')),
      );
      await tester.pump();
      expect(find.text('会话'), findsOneWidget);
      expect(find.text('对话'), findsNothing);
    },
  );

  testWidgets(
    'Markdown heading->list spacing is 4dp and inline code wraps cleanly at phone and desktop widths',
    (tester) async {
      await tester.runAsync(_loadBrutalFonts);

      const source =
          '# Environment update\n'
          ' - Primary working directory: /home/ubuntu/.raft/agents/06608b1a/slock-ro\n'
          ' - See `packages/web/src/components/agentContextView` and **AGENTS.md**.';

      // Phone width: 390 - 32 (column margin) - 40 (gutter) = 318dp markdown width.
      await tester.pumpWidget(
        _host(
          tester: tester,
          width: 390,
          height: 844,
          const Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 318,
              child: RaftAgentContextViewMarkdown(source: source),
            ),
          ),
        ),
      );
      final headingFinder = find.textContaining(
        'Environment update',
        findRichText: true,
      );
      final bullet1Finder = find.textContaining(
        'Primary working directory',
        findRichText: true,
      );
      final bullet2Finder = find.textContaining(
        'agentContextView',
        findRichText: true,
      );
      final headingRect = tester.getRect(headingFinder);
      final bullet1Rect = tester.getRect(bullet1Finder);
      expect(bullet1Rect.top - headingRect.bottom, closeTo(4.0, 0.5));

      final bullet2Para = tester.renderObject<RenderParagraph>(bullet2Finder);
      final phoneText = bullet2Para.text.toPlainText();
      final seeBox = bullet2Para
          .getBoxesForSelection(
            const TextSelection(baseOffset: 0, extentOffset: 3),
          )
          .first;
      final codeIdx = phoneText.indexOf('packages');
      final codeBoxes = bullet2Para.getBoxesForSelection(
        TextSelection(
          baseOffset: codeIdx,
          extentOffset: phoneText.indexOf(' and'),
        ),
      );
      final agentsIdx = phoneText.indexOf('AGENTS.md');
      final agentsBox = bullet2Para
          .getBoxesForSelection(
            TextSelection(baseOffset: agentsIdx, extentOffset: agentsIdx + 9),
          )
          .first;
      // On phone (390dp / 318dp markdown width -> 298dp bullet content width):
      // Line 1: "See " alone
      // Line 2: start of `packages/web/src/components/agentContextView`
      // Line 3: wrapped tail of inline code + " and AGENTS.md."
      // Phone callout line height is 20dp -> 3 lines = 60dp.
      expect(
        codeBoxes.first.top,
        greaterThan(seeBox.bottom - 1),
        reason:
            'Inline code must start on line 2 after "See ": seeBox=$seeBox, '
            'codeBoxes=$codeBoxes, agentsBox=$agentsBox, height=${bullet2Para.size.height}',
      );
      expect(
        codeBoxes.last.top,
        greaterThan(codeBoxes.first.bottom - 1),
        reason: 'Long inline code must wrap onto line 3 at 298dp phone width',
      );
      expect(
        (agentsBox.top - codeBoxes.last.top).abs(),
        lessThan(6.0),
        reason:
            'AGENTS.md must share line 3 with wrapped code tail: '
            'codeLast=${codeBoxes.last}, agentsBox=$agentsBox',
      );
      expect(
        bullet2Para.size.height,
        closeTo(60.0, 2.0),
        reason:
            'Total bullet 2 height should be 3 lines (60dp on phone): height=${bullet2Para.size.height}',
      );

      // Desktop side-column (440dp column inside 1280dp desktop viewport ->
      // 368dp markdown width -> 348dp bullet content width; callout 14/22 -> 66dp).
      await tester.pumpWidget(
        _host(
          tester: tester,
          width: 1280,
          height: 844,
          const Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 368,
              child: RaftAgentContextViewMarkdown(source: source),
            ),
          ),
        ),
      );
      final desktopPara = tester.renderObject<RenderParagraph>(bullet2Finder);
      final desktopText = desktopPara.text.toPlainText();
      final dSeeBox = desktopPara
          .getBoxesForSelection(
            const TextSelection(baseOffset: 0, extentOffset: 3),
          )
          .first;
      final dCodeIdx = desktopText.indexOf('packages');
      final dCodeBoxes = desktopPara.getBoxesForSelection(
        TextSelection(
          baseOffset: dCodeIdx,
          extentOffset: desktopText.indexOf(' and'),
        ),
      );
      final dAgentsIdx = desktopText.indexOf('AGENTS.md');
      final dAgentsBox = desktopPara
          .getBoxesForSelection(
            TextSelection(baseOffset: dAgentsIdx, extentOffset: dAgentsIdx + 9),
          )
          .first;
      // On desktop (440dp / 368dp markdown width -> 348dp bullet content width):
      // Line 1: "See "
      // Line 2: full `packages/web/src/components/agentContextView` pill on one line
      // Line 3: "and AGENTS.md."
      expect(dCodeBoxes.first.top, greaterThan(dSeeBox.bottom - 1));
      expect((dCodeBoxes.last.top - dCodeBoxes.first.top).abs(), lessThan(4.0));
      expect(dAgentsBox.top, greaterThan(dCodeBoxes.first.bottom - 1));
      expect(desktopPara.size.height, closeTo(66.0, 2.0));
    },
  );
}
