// Official Web v1.45 Agent Context View cases (checklist W45-15-15):
//   components.agent-context-view.messages
//   components.agent-context-view.messages.dark
//   components.agent-context-view.messages.phone
//   components.agent-context-view.verified
//   components.agent-context-view.count-matched
//   components.agent-context-view.newer-session-format
//
// Authoritative Web fixture:
//   packages/web/visual-testing/AgentContextViewCases.tsx
//   packages/visual-testing/shared/sharedCases.json (surface: agent-context-view)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/source_time_formatter.dart';
import 'package:raft_flutter/features/agent_runtime_labels.dart';
import 'package:raft_ui/raft_ui.dart';

import '../parity_harness.dart';

const _agentId = 'visual-kirby';
const _viewerUserId = 'visual-user';
const _path = '/home/ubuntu/.raft/agents/06608b1a-f73a-4ccf-95ee-ae63da57b496';

const _view = OpenAgentContextView(
  agentId: _agentId,
  messageId: 'visual-message',
  agentName: 'Kirby',
  agentAvatarUrl: null,
  content: "Started the new-version page; I'll post screenshots when it's up.",
  createdAt: '2026-11-05T10:44:00.000Z',
  conversationId: 'visual-channel',
  hostChannelId: 'visual-channel',
);

/// Verbatim `DELIVERY` from `AgentContextViewCases.tsx`: envelope, two message
/// headers (second with `frames=1` attached frames), inbox notice, task notice.
final String _delivery = const [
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
  'These messages have not been read. Choose when to read them: `raft message read --target <target> --unread` reads one conversation\'s unread messages; `raft message check` reads all of them.',
  '',
  '[Raft task notice: 1 task is waiting on you.',
  '#proj-web:#42 [todo] View Context timeline — newly yours (assigned by @qizhi-wang)',
  'No change → no reply needed.]',
  '',
  'Respond as appropriate. Complete all your work before stopping.',
].join('\n');

final List<AgentContextViewMessage> _messages = [
  const AgentContextViewMessage(
    role: AgentContextViewMessageRole.system,
    parts: [
      AgentContextViewTextPart(
        '# Environment update\n'
        ' - Primary working directory: $_path/slock-ro (was $_path)\n'
        ' - See `packages/web/src/components/agentContextView` and **AGENTS.md**.',
      ),
    ],
  ),
  AgentContextViewMessage(
    role: AgentContextViewMessageRole.user,
    parts: [AgentContextViewTextPart(_delivery)],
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
        toolUseId: 'toolu_01GsMS2UzGf1Di3BBrd1YHdm',
        input: {
          'description': 'Slock web new-version page',
          'subagent_type': 'general-purpose',
          'run_in_background': true,
          'prompt':
              'Build the new-version page in $_path/wt-new-version.\n'
              'Read packages/web/CLAUDE.md first.\n'
              'Compose from raft-ui.\n'
              'Keep to design tokens.\n'
              'Add visual cases.\n'
              'Run the targeted tests.\n'
              'Commit; do not push.\n'
              'Report the files changed.\n'
              'List open questions.',
        },
      ),
    ],
  ),
  const AgentContextViewMessage(
    role: AgentContextViewMessageRole.user,
    parts: [
      AgentContextViewToolResultPart(
        toolName: null,
        toolUseId: 'toolu_01GsMS2UzGf1Di3BBrd1YHdm',
        output:
            'Async agent launched successfully.\n'
            'agentId: a1b2c3d4 (use SendMessage to continue it)',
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
          'command':
              'pnpm --filter @botiverse/raft-web exec vitest run tests/agentContextView.behavior.test.tsx',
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
        output: List<String>.generate(
          40,
          (line) =>
              line == 39 ? 'Tests  1 failed | 72 passed (73)' : '✓ case $line',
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
          'file_path':
              '$_path/wt-ctx-look/packages/web/src/components/agentContextView/AgentContextViewText.tsx',
          'edits': [
            {
              'old_string': 'variant="ghost"',
              'new_string': 'className="text-caption"',
            },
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
          'command':
              'raft message send --channel \'#proj-web\' "Started the new-version page; I\'ll post screenshots when it\'s up."',
        },
      ),
    ],
  ),
];

AgentContextView _baseContext({
  String runtime = 'claude',
  String model = 'claude-opus-4-5',
  AgentContextViewSource source = const AgentContextViewSource(
    kind: AgentContextViewSourceKind.native,
    format: 'claude-jsonl',
    version: '2.1.304',
  ),
  AgentContextViewVerification? verification,
}) => AgentContextView(
  runtime: runtime,
  model: model,
  sessionId: 'visual-session',
  requestAt: '2026-11-05T10:43:58.000Z',
  messageId: _view.messageId,
  tokens: const AgentContextViewTokens(
    input: 2118,
    cacheRead: 182184,
    total: 184302,
  ),
  system: const [
    AgentContextViewSystemBlock(
      text:
          'You are Kirby, the web and design owner of this server.\n\n'
          '## Rules\n'
          '- Compose from raft-ui first.\n'
          '- Use design tokens only.',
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
      inputSchema: {'type': 'object'},
    ),
    AgentContextViewTool(
      name: 'Edit',
      description: 'Edit a file.',
      inputSchema: {'type': 'object'},
    ),
  ],
  messages: _messages,
  compaction: const AgentContextViewNoCompaction(),
  trigger: const AgentContextViewTrigger(
    messageIndex: 8,
    partIndex: 1,
    toolUseId: 'toolu_01Send',
  ),
  redactions: const {},
  source: source,
  verification: verification,
);

const _status = AgentContextViewStatusAvailable(
  runtime: 'claude',
  computer: AgentContextViewNamed(id: 'visual-computer', name: 'kirby-mbp'),
  computerOwner: AgentContextViewNamed(id: _viewerUserId, name: 'Owner'),
  retainedSince: '2026-10-06T00:00:00.000Z',
  retentionDays: 30,
);

/// Mirrors `viewBody(caseId)` in `AgentContextViewCases.tsx`.
AgentContextViewAnswer _answerFor(String caseId) {
  if (caseId.endsWith('.newer-session-format')) {
    return const AgentContextViewAnswerFailed(
      reason: AgentContextViewFailureReason.newerSessionFormat,
      computer: AgentContextViewNamed(id: 'visual-computer', name: 'kirby-mbp'),
      computerOwner: AgentContextViewNamed(id: _viewerUserId, name: 'Owner'),
    );
  }
  if (caseId.endsWith('.verified')) {
    return AgentContextViewAnswerOk(
      context: _baseContext(
        verification: AgentContextViewVerification.verified,
      ),
      raw: '{}',
    );
  }
  if (caseId.endsWith('.count-matched')) {
    return AgentContextViewAnswerOk(
      context: _baseContext(
        runtime: 'kimi-sdk',
        model: 'kimi-k2',
        source: const AgentContextViewSource(
          kind: AgentContextViewSourceKind.native,
          format: 'kimi-wire',
          version: '1.3',
        ),
        verification: AgentContextViewVerification.countMatched,
      ),
      raw: '{}',
    );
  }
  return AgentContextViewAnswerOk(context: _baseContext(), raw: '{}');
}

/// Pins `sourceTimeNow` to `fixtureData.locale.nowEpochMillis` (same instant
/// Playwright fixes via `page.clock.setFixedTime`) and builds a
/// `SourceTimeFormatter` with the shared `Asia/Shanghai` 24h fixture locale.
SourceTimeFormatter _timeFormatter(ParityContext ctx) {
  final localeData =
      (ctx.fixtureData['locale'] as Map?)?.cast<String, dynamic>() ?? const {};
  final nowMillis = (localeData['nowEpochMillis'] as num?)?.toInt();
  if (nowMillis != null) {
    final previousClock = sourceTimeNow;
    final fixedNow = DateTime.fromMillisecondsSinceEpoch(
      nowMillis,
      isUtc: true,
    );
    sourceTimeNow = () => fixedNow;
    ctx.onDispose(() => sourceTimeNow = previousClock);
  }
  return SourceTimeFormatter(
    locale: (ctx.caseJson['locale'] as String?) ?? 'en',
    preferredTimezone: (localeData['timezone'] as String?) ?? 'Asia/Shanghai',
    preferredTimeFormat:
        sourceTimeFormatPreference(localeData['timeFormat'] as String?) ??
        SourceTimeFormat.twentyFourHour,
  );
}

Widget _buildCase(ParityContext ctx) {
  final caseId = ctx.id;
  final isPhone = caseId.endsWith('.phone');
  final isVerified = caseId.endsWith('.verified');
  final isNewerFormat = caseId.endsWith('.newer-session-format');
  final answer = _answerFor(caseId);
  final contextData = answer is AgentContextViewAnswerOk
      ? answer.context
      : null;
  final failed = answer is AgentContextViewAnswerFailed ? answer : null;
  final timeFmt = _timeFormatter(ctx);

  ctx.captureEvidence['agentContextView'] = {
    'caseId': caseId,
    'layout': isPhone ? 'phone' : 'desktop-column',
    'runtime': contextData?.runtime ?? _status.runtime,
    'runtimeDisplayName': runtimeDisplayNameOf(
      contextData?.runtime ?? _status.runtime,
    ),
    'model': contextData?.model,
    'verification': contextData?.verification?.wire,
    'failureReason': failed?.reason.wire,
    'openComputerOffered': isNewerFormat,
    'formattedViewCreatedAt': timeFmt.messageTime(_view.createdAt),
    'formattedRequestAt': contextData?.requestAt != null
        ? timeFmt.mediumDateTime(contextData!.requestAt)
        : null,
    'formattedRetainedSince': _status.retainedSince != null
        ? timeFmt.compactDate(_status.retainedSince)
        : null,
  };

  final body = RaftAgentContextViewBody(
    view: _view,
    statusEntry: const AgentContextViewStatusEntryLoaded(_status),
    answer: answer,
    viewedBy: const [],
    currentUserId: _viewerUserId,
    runtimeDisplayName: runtimeDisplayNameOf,
    formatMessageTime: timeFmt.messageTime,
    formatMediumDateTime: timeFmt.mediumDateTime,
    formatCompactDate: timeFmt.compactDate,
    formatShortDateTime: timeFmt.shortDateTime,
    onRetry: () {},
    onOpenComputer: isNewerFormat ? () {} : null,
    // React's initial scrollToIndex runs on commit 1 with scrollMargin == 0 so
    // center alignment clamps to scrollTop == 0 in >=1000px visual viewports.
    autoScrollToTrigger: false,
  );

  if (isPhone) {
    // `<main data-visual-case={caseId} className="min-h-screen bg-layer-canvas">
    //   <AgentContextViewPage />
    // </main>` — modal-viewport (`selector: "body"`).
    return RaftInteractionScope(
      interaction: RaftInteraction.touchMode,
      child: Builder(
        builder: (context) {
          final t = RaftTokens.of(context);
          return Material(
            color: t.ui.layerCanvas,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RaftAgentContextViewPhoneHeader(
                  view: _view,
                  onBack: () {},
                  verifiedSource: isVerified
                      ? AgentContextViewSourceKind.native
                      : null,
                  onCopyRaw: answer is AgentContextViewAnswerOk ? () {} : null,
                  formatMessageTime: timeFmt.messageTime,
                ),
                Expanded(child: body),
              ],
            ),
          );
        },
      ),
    );
  }

  // `<main className="flex h-screen justify-end bg-layer-sidebar">
  //   <section data-visual-case={caseId}
  //     className="flex h-full w-[440px] min-w-0 flex-col border-s border-line-seam bg-layer-canvas">`
  return RaftInteractionScope(
    interaction: RaftInteraction.pointerMode,
    child: Builder(
      builder: (context) {
        final t = RaftTokens.of(context);
        return Material(
          color: t.ui.layerSidebar,
          child: Align(
            alignment: Alignment.topRight,
            child: ctx.target(
              Container(
                width: 440,
                height: ctx.height,
                decoration: BoxDecoration(
                  color: t.ui.layerCanvas,
                  border: Border(
                    left: BorderSide(
                      color: t.ui.lineSeam,
                      width: RaftSpace.hairline,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RaftPanelHeaderBar(
                      title: raftText(context, 'Context'),
                      background: t.ui.layerCanvas,
                      desktopBar: true,
                      titleSuffix: isVerified
                          ? const RaftAgentContextViewVerifiedMark(
                              source: AgentContextViewSourceKind.native,
                            )
                          : null,
                    ),
                    Expanded(child: body),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

Future<void> _settleContextView(WidgetTester t, ParityContext ctx) async {
  // Drain post-frame `autoScrollToTrigger` callbacks (up to 3 jump attempts).
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
  expect(find.byType(RaftAgentContextViewBody), findsOneWidget);
  if (ctx.id.endsWith('.phone')) {
    expect(find.byKey(const ValueKey('agent-context-view-back')), findsOne);
    expect(find.byKey(const ValueKey('agent-context-view-copy-raw')), findsOne);
  } else if (ctx.id.endsWith('.verified')) {
    expect(find.byKey(const ValueKey('agent-context-view-verified')), findsOne);
  } else if (ctx.id.endsWith('.count-matched')) {
    expect(
      find.byKey(const ValueKey('agent-context-view-count-matched')),
      findsOne,
    );
  } else if (ctx.id.endsWith('.newer-session-format')) {
    expect(
      find.byKey(const ValueKey('agent-context-view-newerSessionFormat')),
      findsOne,
    );
    expect(
      find.byKey(const ValueKey('agent-context-view-open-computer')),
      findsOne,
    );
  }
}

final ParityCase _desktopCase = ParityCase(
  widgets: const [
    'raft_ui:RaftPanelHeaderBar',
    'raft_ui:RaftAgentContextViewVerifiedMark',
    'raft_ui:RaftAgentContextViewBody',
    'raft_ui:RaftAgentContextViewMessagePreview',
    'raft_ui:RaftAgentContextViewFactsSection',
    'raft_ui:RaftAgentContextViewToolbar',
    'raft_ui:RaftAgentContextViewRaftNotice',
  ],
  notes:
      'AgentContextViewCases.tsx: 440px desktop side column on bg-layer-canvas '
      'with a 1px left border-line-seam, PanelHeader ("Context" + Verified mark '
      'on .verified) and RaftAgentContextViewBody.',
  settle: const Duration(milliseconds: 200),
  build: _buildCase,
  interact: _settleContextView,
);

final ParityCase _phoneCase = ParityCase(
  widgets: const [
    'raft_ui:RaftAgentContextViewPhoneHeader',
    'raft_ui:RaftAgentContextViewBody',
    'raft_ui:RaftAgentContextViewMessagePreview',
    'raft_ui:RaftAgentContextViewFactsSection',
    'raft_ui:RaftAgentContextViewToolbar',
    'raft_ui:RaftAgentContextViewRaftNotice',
  ],
  notes:
      'AgentContextViewCases.tsx: 390x1400 phone modal-viewport page on '
      'bg-layer-canvas with RaftAgentContextViewPhoneHeader and '
      'RaftAgentContextViewBody.',
  settle: const Duration(milliseconds: 200),
  build: _buildCase,
  interact: _settleContextView,
);

final Map<String, ParityCase> officialAgentContextViewCases = {
  'components.agent-context-view.messages': _desktopCase,
  'components.agent-context-view.messages.dark': _desktopCase,
  'components.agent-context-view.messages.phone': _phoneCase,
  'components.agent-context-view.verified': _desktopCase,
  'components.agent-context-view.count-matched': _desktopCase,
  'components.agent-context-view.newer-session-format': _desktopCase,
};
