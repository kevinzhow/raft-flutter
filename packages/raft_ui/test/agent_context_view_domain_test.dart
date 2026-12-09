import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/src/agent_context_view/agent_context_view_filter.dart';
import 'package:raft_ui/src/agent_context_view/agent_context_view_model.dart';
import 'package:raft_ui/src/agent_context_view/raft_delivery_parse.dart';

const _visualPath =
    '/home/kevinzhow/.raft/agents/06608b1a-f73a-4ccf-95ee-ae63da57b496';

Map<String, Object?> _nativeExampleJson() => {
  'runtime': 'claude',
  'model': 'claude-opus-4-5',
  'sessionId': 'session-1',
  'requestAt': '2026-11-04T08:00:00.000Z',
  'messageId': 'msg-1',
  'tokens': {'input': 1200, 'cacheRead': 48000, 'total': 50000},
  'system': [
    {'text': 'You are an agent in Raft.'},
    {'text': 'Workspace rules.'},
  ],
  'tools': [
    {
      'name': 'Bash',
      'description': 'Run a shell command.',
      'inputSchema': {
        'type': 'object',
        'properties': {
          'command': {'type': 'string'},
        },
        'required': ['command'],
      },
    },
    {'name': 'Read', 'description': '', 'inputSchema': null},
  ],
  'messages': [
    {
      'role': 'user',
      'parts': [
        {'kind': 'text', 'text': 'New message in #general: can you check CI?'},
      ],
    },
    {
      'role': 'assistant',
      'parts': [
        {'kind': 'thinking', 'text': 'I should look at the CI run first.'},
        {
          'kind': 'tool_use',
          'toolName': 'Bash',
          'toolUseId': 'toolu_1',
          'input': {'command': 'gh run list --limit 1'},
        },
      ],
    },
    {
      'role': 'user',
      'parts': [
        {
          'kind': 'tool_result',
          'toolName': 'Bash',
          'toolUseId': 'toolu_1',
          'output': 'completed success',
          'isError': false,
        },
        {'kind': 'image', 'mediaType': 'image/png', 'sizeBytes': 48213},
      ],
    },
    {
      'role': 'assistant',
      'parts': [
        {'kind': 'thinking', 'text': null},
        {'kind': 'text', 'text': 'Replying.'},
        {
          'kind': 'tool_use',
          'toolName': 'Bash',
          'toolUseId': 'toolu_2',
          'input': {
            'command': "raft message send --target '#general' 'CI is green'",
          },
        },
      ],
    },
  ],
  'compaction': {'happened': false},
  'trigger': {'messageIndex': 3, 'partIndex': 2, 'toolUseId': 'toolu_2'},
  'redactions': {'jwt': 1, 'secret_assignment': 2},
  'source': {'kind': 'native', 'format': 'claude-jsonl', 'version': '2.1.0'},
};

Map<String, Object?> _capturedExampleJson() => {
  'runtime': 'codex',
  'model': null,
  'sessionId': 'thread-9',
  'requestAt': null,
  'messageId': 'msg-2',
  'tokens': {'input': null, 'cacheRead': null, 'total': null},
  'system': <Object?>[],
  'tools': <Object?>[],
  'messages': [
    {
      'role': 'system',
      'parts': [
        {'kind': 'compaction', 'text': null},
      ],
    },
    {
      'role': 'tool',
      'parts': [
        {
          'kind': 'tool_result',
          'toolName': null,
          'toolUseId': null,
          'output': '',
          'isError': true,
        },
      ],
    },
  ],
  'compaction': {
    'happened': true,
    'summary': {'kind': 'encrypted'},
  },
  'trigger': null,
  'redactions': <String, Object?>{},
  'source': {'kind': 'captured', 'format': 'provider-request', 'version': null},
};

/// Exact `DELIVERY` fixture from `packages/web/visual-testing/AgentContextViewCases.tsx`.
final String _visualDeliveryFixture = [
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

/// Exact `CONTEXT` fixture from `packages/web/visual-testing/AgentContextViewCases.tsx`.
Map<String, Object?> _visualContextFixtureJson() => {
  'runtime': 'claude',
  'model': 'claude-opus-4-5',
  'sessionId': 'visual-session',
  'requestAt': '2026-11-05T10:43:58.000Z',
  'messageId': 'visual-message',
  'tokens': {'input': 2118, 'cacheRead': 182184, 'total': 184302},
  'system': [
    {
      'text': 'You are Kirby, the web and design owner of this server.\n\n## Rules\n- Compose from raft-ui first.\n- Use design tokens only.',
    },
  ],
  'tools': [
    {
      'name': 'Agent',
      'description': 'Launch a sub-agent for a task.',
      'inputSchema': {'type': 'object'},
    },
    {
      'name': 'Bash',
      'description': 'Run a command.',
      'inputSchema': {'type': 'object'},
    },
    {
      'name': 'Edit',
      'description': 'Edit a file.',
      'inputSchema': {'type': 'object'},
    },
  ],
  'messages': [
    {
      'role': 'system',
      'parts': [
        {
          'kind': 'text',
          'text':
              '# Environment update\n - Primary working directory: $_visualPath/slock-ro (was $_visualPath)\n - See `packages/web/src/components/agentContextView` and **AGENTS.md**.',
        },
      ],
    },
    {
      'role': 'user',
      'parts': [
        {'kind': 'text', 'text': _visualDeliveryFixture},
      ],
    },
    {
      'role': 'assistant',
      'parts': [
        {'kind': 'thinking', 'text': null},
        {
          'kind': 'text',
          'text': 'Starting a sub-agent for the new-version page.',
        },
        {
          'kind': 'tool_use',
          'toolName': 'Agent',
          'toolUseId': 'toolu_01GsMS2UzGf1Di3BBrd1YHdm',
          'input': {
            'description': 'Slock web new-version page',
            'subagent_type': 'general-purpose',
            'run_in_background': true,
            'prompt':
                'Build the new-version page in $_visualPath/wt-new-version.\nRead packages/web/CLAUDE.md first.\nCompose from raft-ui.\nKeep to design tokens.\nAdd visual cases.\nRun the targeted tests.\nCommit; do not push.\nReport the files changed.\nList open questions.',
          },
        },
      ],
    },
    {
      'role': 'user',
      'parts': [
        {
          'kind': 'tool_result',
          'toolName': null,
          'toolUseId': 'toolu_01GsMS2UzGf1Di3BBrd1YHdm',
          'output': 'Async agent launched successfully.\nagentId: a1b2c3d4 (use SendMessage to continue it)',
          'isError': false,
        },
      ],
    },
    {
      'role': 'assistant',
      'parts': [
        {
          'kind': 'tool_use',
          'toolName': 'Bash',
          'toolUseId': 'toolu_01Test',
          'input': {
            'command': 'pnpm --filter @botiverse/raft-web exec vitest run tests/agentContextView.behavior.test.tsx',
            'description': 'Run the View Context tests',
          },
        },
      ],
    },
    {
      'role': 'user',
      'parts': [
        {
          'kind': 'tool_result',
          'toolName': 'Bash',
          'toolUseId': 'toolu_01Test',
          'output': List.generate(
            40,
            (line) => line == 39
                ? 'Tests  1 failed | 72 passed (73)'
                : '✓ case $line',
          ).join('\n'),
          'isError': true,
        },
      ],
    },
    {
      'role': 'assistant',
      'parts': [
        {
          'kind': 'tool_use',
          'toolName': 'Edit',
          'toolUseId': 'toolu_01Edit',
          'input': {
            'file_path':
                '$_visualPath/wt-ctx-look/packages/web/src/components/agentContextView/AgentContextViewText.tsx',
            'edits': [
              {
                'old_string': 'variant="ghost"',
                'new_string': 'className="text-caption"',
              },
            ],
          },
        },
      ],
    },
    {
      'role': 'user',
      'parts': [
        {
          'kind': 'tool_result',
          'toolName': 'Edit',
          'toolUseId': 'toolu_01Edit',
          'output': 'The file has been updated.',
          'isError': false,
        },
      ],
    },
    {
      'role': 'assistant',
      'parts': [
        {'kind': 'text', 'text': 'Posting the update.'},
        {
          'kind': 'tool_use',
          'toolName': 'Bash',
          'toolUseId': 'toolu_01Send',
          'input': {
            'command': "raft message send --channel '#proj-web' \"Started the new-version page; I'll post screenshots when it's up.\"",
          },
        },
      ],
    },
  ],
  'compaction': {'happened': false},
  'trigger': {'messageIndex': 8, 'partIndex': 1, 'toolUseId': 'toolu_01Send'},
  'redactions': <String, Object?>{},
  'source': {'kind': 'native', 'format': 'claude-jsonl', 'version': '2.1.304'},
};

Map<String, Object?> _deepCopy(Map<String, Object?> map) =>
    jsonDecode(jsonEncode(map)) as Map<String, Object?>;

void main() {
  group('parseAgentContextView', () {
    test('parses native and captured examples faithfully', () {
      final nativeResult = parseAgentContextView(_nativeExampleJson());
      expect(nativeResult, isA<AgentContextViewParseOk>());
      final native = (nativeResult as AgentContextViewParseOk).context;
      expect(native.runtime, 'claude');
      expect(native.model, 'claude-opus-4-5');
      expect(
        native.tokens,
        const AgentContextViewTokens(
          input: 1200,
          cacheRead: 48000,
          total: 50000,
        ),
      );
      expect(native.system.length, 2);
      expect(native.tools.length, 2);
      expect(native.messages.length, 4);
      expect(native.compaction, const AgentContextViewNoCompaction());
      expect(
        native.trigger,
        const AgentContextViewTrigger(
          messageIndex: 3,
          partIndex: 2,
          toolUseId: 'toolu_2',
        ),
      );
      expect(native.redactions, {
        DiagnosticRedactionKind.jwt: 1,
        DiagnosticRedactionKind.secretAssignment: 2,
      });
      expect(
        native.source,
        const AgentContextViewSource(
          kind: AgentContextViewSourceKind.native,
          format: 'claude-jsonl',
          version: '2.1.0',
        ),
      );
      expect(native.verification, isNull);

      final capturedResult = parseAgentContextView(_capturedExampleJson());
      expect(capturedResult, isA<AgentContextViewParseOk>());
      final captured = (capturedResult as AgentContextViewParseOk).context;
      expect(captured.runtime, 'codex');
      expect(captured.model, isNull);
      expect(captured.requestAt, isNull);
      expect(
        captured.compaction,
        const AgentContextViewCompacted(
          summary: AgentContextViewCompactionEncryptedSummary(),
        ),
      );
      expect(captured.trigger, isNull);
      expect(captured.redactions, isEmpty);
    });

    test('parses compaction text summary and null summary', () {
      for (final (wire, expected) in [
        (
          {
            'happened': true,
            'summary': {'kind': 'text', 'text': 'Earlier: fixed CI.'},
          },
          const AgentContextViewCompacted(
            summary: AgentContextViewCompactionTextSummary(
              'Earlier: fixed CI.',
            ),
          ),
        ),
        (
          {'happened': true, 'summary': null},
          const AgentContextViewCompacted(summary: null),
        ),
      ]) {
        final copy = _deepCopy(_nativeExampleJson())..['compaction'] = wire;
        final result = parseAgentContextView(copy);
        expect(result, isA<AgentContextViewParseOk>());
        expect(
          (result as AgentContextViewParseOk).context.compaction,
          expected,
        );
      }
    });

    test('drops unknown fields and preserves unknown part kinds clamped to 64 chars', () {
      final wire = _deepCopy(_nativeExampleJson());
      wire['extra'] = 'ignored';
      final longKind = 'a' * 80;
      final messages = wire['messages']! as List<Object?>;
      final firstParts =
          (messages[0]! as Map<String, Object?>)['parts']! as List<Object?>;
      firstParts.insert(0, {'kind': 'audio', 'seconds': 3});
      firstParts.insert(1, {'kind': longKind});

      final parsed = parseAgentContextView(wire);
      expect(parsed, isA<AgentContextViewParseOk>());
      final ctx = (parsed as AgentContextViewParseOk).context;
      expect(
        ctx.messages[0].parts[0],
        const AgentContextViewUnknownPart('audio'),
      );
      expect(ctx.messages[0].parts[1], AgentContextViewUnknownPart('a' * 64));
      expect(
        ctx.trigger,
        const AgentContextViewTrigger(
          messageIndex: 3,
          partIndex: 2,
          toolUseId: 'toolu_2',
        ),
      );
    });

    test('drops unknown or <=0 redactions and rejects negative counts', () {
      final wire = _deepCopy(_nativeExampleJson());
      wire['redactions'] = {'jwt': 2, 'some_future_kind': 4, 'bearer': 0};
      final parsed = parseAgentContextView(wire);
      expect(parsed, isA<AgentContextViewParseOk>());
      expect((parsed as AgentContextViewParseOk).context.redactions, {
        DiagnosticRedactionKind.jwt: 2,
      });

      final bad = _deepCopy(_nativeExampleJson());
      bad['redactions'] = {'jwt': -1};
      final failed = parseAgentContextView(bad);
      expect(failed, isA<AgentContextViewParseError>());
      expect(
        (failed as AgentContextViewParseError).error,
        'invalid context.redactions.jwt',
      );
    });

    test('refuses malformed views with the exact failing path', () {
      final cases = <(String, void Function(Map<String, Object?>))>[
        ('context.runtime', (v) => v['runtime'] = ''),
        ('context.requestAt', (v) => v['requestAt'] = 'yesterday'),
        ('context.requestAt', (v) => v['requestAt'] = '2026-13-45T00:00:00Z'),
        (
          'context.tokens.total',
          (v) => v['tokens'] = {'input': 1, 'cacheRead': 0, 'total': 1.5},
        ),
        (
          'context.tools[0].inputSchema',
          (v) => ((v['tools']! as List)[0] as Map)['inputSchema'] = {
            'n': double.nan,
          },
        ),
        (
          'context.messages[0].role',
          (v) => ((v['messages']! as List)[0] as Map)['role'] = 'developer',
        ),
        (
          'context.messages[1].parts[1].input',
          (v) => (((v['messages']! as List)[1] as Map)['parts'] as List)[1] = {
            'kind': 'tool_use',
            'toolName': 'Bash',
            'toolUseId': 'toolu_1',
          },
        ),
        (
          'context.messages[2].parts[1].data',
          (v) =>
              ((((v['messages']! as List)[2] as Map)['parts'] as List)[1]
                      as Map)['data'] =
                  'iVBORw0KGgo=',
        ),
        (
          'context.messages[2].parts[1].data',
          (v) =>
              ((((v['messages']! as List)[2] as Map)['parts'] as List)[1]
                      as Map)['bytes'] =
                  'abc',
        ),
        (
          'context.messages[2].parts[1].data',
          (v) =>
              ((((v['messages']! as List)[2] as Map)['parts'] as List)[1]
                      as Map)['base64'] =
                  'abc',
        ),
        (
          'context.trigger.partIndex',
          (v) => v['trigger'] = {
            'messageIndex': 3,
            'partIndex': 1,
            'toolUseId': null,
          },
        ),
        (
          'context.trigger.partIndex',
          (v) => v['trigger'] = {
            'messageIndex': 9,
            'partIndex': 0,
            'toolUseId': null,
          },
        ),
        (
          'context.trigger.toolUseId',
          (v) => v['trigger'] = {
            'messageIndex': 3,
            'partIndex': 2,
            'toolUseId': 'toolu_1',
          },
        ),
        (
          'context.compaction.summary',
          (v) => v['compaction'] = {'happened': true, 'summary': 'encrypted'},
        ),
        (
          'context.source.kind',
          (v) =>
              v['source'] = {'kind': 'guessed', 'format': 'x', 'version': null},
        ),
      ];

      for (final (path, mutate) in cases) {
        final wire = _deepCopy(_nativeExampleJson());
        mutate(wire);
        final res = parseAgentContextView(wire);
        expect(res, isA<AgentContextViewParseError>(), reason: path);
        expect(
          (res as AgentContextViewParseError).error,
          'invalid $path',
          reason: path,
        );
      }

      final nullRes = parseAgentContextView(null);
      expect(nullRes, isA<AgentContextViewParseError>());
      expect((nullRes as AgentContextViewParseError).error, 'invalid context');
    });

    test(
      'parses verification when known and drops unknown or missing values',
      () {
        for (final (raw, expected) in [
          ('verified', AgentContextViewVerification.verified),
          ('count_matched', AgentContextViewVerification.countMatched),
          ('a_newer_state', null),
          (null, null),
        ]) {
          final wire = _deepCopy(_nativeExampleJson());
          if (raw != null) wire['verification'] = raw;
          final res = parseAgentContextView(wire) as AgentContextViewParseOk;
          expect(res.context.verification, expected);
        }
      },
    );
  });

  group('parseAgentContextViewAnswer & body state', () {
    test('preserves raw context JSON with unknown fields on ok:true', () {
      final ctx = _deepCopy(_nativeExampleJson())..['futureField'] = 42;
      final body = jsonEncode({'ok': true, 'context': ctx});
      final answer = parseAgentContextViewAnswer(body);
      expect(answer, isA<AgentContextViewAnswerOk>());
      final ok = answer as AgentContextViewAnswerOk;
      expect(ok.context.messageId, 'msg-1');
      expect(ok.raw, contains('"futureField": 42'));
      expect(ok.raw, contains('\n  '));
    });

    test('parses ok:false with failure reason, tooLargeCause, computer, computerOwner', () {
      final tooLarge = parseAgentContextViewAnswer(
        jsonEncode({
          'ok': false,
          'reason': 'too_large',
          'tooLargeCause': 'session_file',
          'computer': {'id': 'c1', 'name': 'kirby-mbp'},
          'computerOwner': {'id': 'u1', 'name': 'Owner'},
        }),
      );
      expect(
        tooLarge,
        const AgentContextViewAnswerFailed(
          reason: AgentContextViewFailureReason.tooLarge,
          tooLargeCause: AgentContextViewTooLargeCause.sessionFile,
          computer: AgentContextViewNamed(id: 'c1', name: 'kirby-mbp'),
          computerOwner: AgentContextViewNamed(id: 'u1', name: 'Owner'),
        ),
      );

      // tooLargeCause ignored when reason is not too_large.
      final notFound = parseAgentContextViewAnswer(
        jsonEncode({
          'ok': false,
          'reason': 'not_found',
          'tooLargeCause': 'session_file',
        }),
      );
      expect(
        notFound,
        const AgentContextViewAnswerFailed(
          reason: AgentContextViewFailureReason.notFound,
        ),
      );
    });

    test('returns readFailed for malformed JSON, invalid context, or unknown reason', () {
      for (final raw in [
        '{truncated',
        'null',
        jsonEncode({'ok': true, 'context': null}),
        jsonEncode({'ok': false, 'reason': 'disk_on_fire'}),
      ]) {
        expect(
          parseAgentContextViewAnswer(raw),
          const AgentContextViewAnswerFailed(
            reason: AgentContextViewFailureReason.readFailed,
          ),
          reason: raw,
        );
      }
    });

    test('agentContextViewBodyState maps every status and answer state', () {
      expect(
        agentContextViewBodyState(null),
        const AgentContextViewBodyLoading(),
      );
      expect(
        agentContextViewBodyState(const AgentContextViewStatusEntryLoading()),
        const AgentContextViewBodyLoading(),
      );
      expect(
        agentContextViewBodyState(const AgentContextViewStatusEntryGone()),
        const AgentContextViewBodyGone(),
      );
      expect(
        agentContextViewBodyState(const AgentContextViewStatusEntryFailed()),
        const AgentContextViewBodyBanner(
          reason: AgentContextViewBannerReason.statusFailed,
          retry: true,
        ),
      );

      final avail = parseAgentContextViewStatus({
        'runtime': 'claude',
        'computer': {'id': 'c1', 'name': 'kirby-mbp'},
        'computerOwner': {'id': 'u1', 'name': 'Owner'},
        'retainedSince': '2026-10-06T00:00:00.000Z',
        'retentionDays': 30,
        'state': 'available',
      })!;
      expect(avail, isA<AgentContextViewStatusAvailable>());

      final unavail = parseAgentContextViewStatus({
        'runtime': 'gemini',
        'computer': null,
        'computerOwner': null,
        'retainedSince': null,
        'retentionDays': 30,
        'state': 'unavailable',
        'reason': 'unsupported_runtime',
      })!;
      expect(
        agentContextViewBodyState(AgentContextViewStatusEntryLoaded(unavail)),
        const AgentContextViewBodyEmpty(
          AgentContextViewEmptyReason.unsupportedRuntime,
        ),
      );

      final entry = AgentContextViewStatusEntryLoaded(avail);
      expect(
        agentContextViewBodyState(entry),
        const AgentContextViewBodyLoading(),
      );
      expect(
        agentContextViewBodyState(entry, const AgentContextViewAnswerGone()),
        const AgentContextViewBodyGone(),
      );
      expect(
        agentContextViewBodyState(
          entry,
          const AgentContextViewAnswerFailed(
            reason: AgentContextViewFailureReason.tooLarge,
            tooLargeCause: AgentContextViewTooLargeCause.request,
          ),
        ),
        const AgentContextViewBodyBanner(
          reason: AgentContextViewBannerReason.tooLarge,
          retry: false,
          tooLargeCause: AgentContextViewTooLargeCause.request,
        ),
      );
      expect(
        agentContextViewBodyState(
          entry,
          const AgentContextViewAnswerFailed(
            reason: AgentContextViewFailureReason.offline,
          ),
        ),
        const AgentContextViewBodyBanner(
          reason: AgentContextViewBannerReason.offline,
          retry: true,
        ),
      );
      expect(
        agentContextViewBodyState(
          entry,
          const AgentContextViewAnswerFailed(
            reason: AgentContextViewFailureReason.newerSessionFormat,
          ),
        ),
        const AgentContextViewBodyBanner(
          reason: AgentContextViewBannerReason.newerSessionFormat,
          retry: false,
        ),
      );
    });

    test(
      'parseAgentContextViewRecords reads human and agent audit entries',
      () {
        final records = parseAgentContextViewRecords({
          'views': [
            {
              'viewer': {'id': 'u1', 'name': 'alice'},
              'at': '2026-11-05T10:45:00.000Z',
              'outcome': 'ok',
            },
            {
              'viewer': {'id': 'a2', 'name': 'bot'},
              'at': '2026-11-05T10:46:00.000Z',
              'outcome': 'ok',
              'viewerKind': 'agent',
              'query': {'mode': 'search', 'query': 'CI', 'matches': 3},
              'grant': {
                'id': 'grant-1',
                'granter': {'id': 'u1', 'name': 'alice'},
              },
            },
          ],
        })!;
        expect(records.length, 2);
        expect(records[0].isAgentViewer, isFalse);
        expect(records[1].isAgentViewer, isTrue);
        expect(
          records[1].query,
          const AgentContextViewSearchQueryRecord(query: 'CI', matches: 3),
        );
        expect(
          records[1].grant,
          const AgentContextViewGrantRecord(
            id: 'grant-1',
            granter: AgentContextViewNamed(id: 'u1', name: 'alice'),
          ),
        );
      },
    );
  });

  group('parseRaftDelivery', () {
    final legacyInbox = [
      '[Raft inbox notice:',
      'Inbox update: 3 messages pending your read across all conversations; 2 changed targets',
      '#general  pending: 2 messages · first msg=00000000 · latest sender @richard · latest msg=00000000 · you were mentioned',
      '  latest @richard: "hello, can you look at [this]?" (preview; still unread, full text: raft message read --target "#general" --unread)',
      'dm:@bob  pending: 1 message · latest sender @bob',
      ']',
      'These messages have not been read. Choose when to read them: `raft message read --target <target> --unread` reads one conversation\'s unread messages; `raft message check` reads all of them.',
    ].join('\n');

    final taskNotice = [
      '[Raft task notice: 2 tasks are waiting on you.',
      '#wg-task-v2:#9 [in_progress] Idle nudge [draft — untouched for 2h',
      '#proj:#4 [todo] Rollout checklist — newly yours (assigned by @stdrc)',
      'For each task:',
      '- A todo you can work on now: start it.',
      'No change → no reply needed.]',
    ].join('\n');

    const headerSample =
        '[target=#proj-web msg=3f2a91c0 time=2026-11-06 09:41:00Z type=human] @mira (Asia/Shanghai) — designer: Can you check why the invite email still says "workspace"?\n'
        '  │ A screenshot of the welcome step would help too. [1 attachment: shot.png (id:aaaa1111) — use raft attachment view to download]';

    test('returns null for plain text and mid-line markers', () {
      expect(
        parseRaftDelivery(
          'Fix strings. See [docs](https://x.example) and [Raft] later.',
        ),
        isNull,
      );
      expect(
        parseRaftDelivery(
          'I typed [target=nothing] mid-line and [Raft is great] mid-line too.',
        ),
        isNull,
      );
    });

    test('parses legacy inbox notice including guidance line', () {
      final delivery = parseRaftDelivery(legacyInbox)!;
      expect(delivery.notices, 1);
      final notice = delivery.segments.single as RaftInboxNoticeSegment;
      expect(notice.pendingTotal, 3);
      expect(notice.targets, const [
        RaftInboxTarget(
          target: '#general',
          pending: 2,
          latestSender: 'richard',
          preview: 'hello, can you look at [this]?',
          mentioned: true,
        ),
        RaftInboxTarget(
          target: 'dm:@bob',
          pending: 1,
          latestSender: 'bob',
          preview: null,
          mentioned: false,
        ),
      ]);
      expect(legacyInbox.substring(notice.start, notice.end), legacyInbox);
    });

    test('parses RFC 081 inbox rows and opener-header inbox notices', () {
      final rfc081 = [
        '[Raft inbox notice:',
        'Inbox update: 4 messages pending your read across all conversations; 3 changed targets',
        '#general · first msg=00000000 · mentions you · 1 new, not yet delivered · latest @richard · attention_hint={"kind":"mention"}',
        '  "hey, can you look?" (preview)',
        '  read: raft inbox read --target "#general"',
        'task #proj:#7 · 2 unread · mentions you 2x · latest @mira',
        '  "a long message…" (truncated preview)',
        'Third-party app events · 3 not in this list · latest @stamp · fetch with raft message check',
        ']',
        'Read one item at a time with `raft inbox read --target <item>`; `raft inbox check` lists them all.',
      ].join('\n');
      final delivery = parseRaftDelivery(rfc081)!;
      final inbox = delivery.segments.single as RaftInboxNoticeSegment;
      expect(inbox.pendingTotal, 4);
      expect(inbox.targets, const [
        RaftInboxTarget(
          target: '#general',
          pending: 1,
          latestSender: 'richard',
          preview: 'hey, can you look?',
          mentioned: true,
        ),
        RaftInboxTarget(
          target: '#proj:#7',
          pending: 2,
          latestSender: 'mira',
          preview: 'a long message…',
          mentioned: true,
        ),
        RaftInboxTarget(
          target: 'Third-party app events',
          pending: 3,
          latestSender: 'stamp',
          preview: null,
          mentioned: false,
        ),
      ]);

      final withHeader = [
        'New message received:',
        '',
        '[Raft inbox notice: new since your last notice, in 3 targets',
        'Waiting on you, longest first:',
        '#proj-x · 3 unread · mentions you · latest @alice',
        '  "@Sage can you check [section 3]?" (preview)',
        '  read: raft inbox read --target "#proj-x"',
        'dm:@bob',
        '  read: raft inbox read --target "dm:@bob"',
        '#ops · 2 messages below · latest @carol',
        '  [target=#ops msg=3f2a91c0 time=2026-11-06 09:41:00Z type=human] @carol: first line',
        '    │ second line with a ] bracket',
        'Older unread: 4 messages in 2 targets. List everything: raft inbox check',
        ']',
        '',
        'Respond as appropriate.',
      ].join('\n');
      final headerDelivery = parseRaftDelivery(withHeader)!;
      expect(headerDelivery.notices, 1);
      expect(headerDelivery.segments.length, 3);
      final hInbox = headerDelivery.segments[1] as RaftInboxNoticeSegment;
      expect(hInbox.reason, RaftInboxReason.newMessages);
      expect(hInbox.older, const RaftInboxOlderUnread(messages: 4, targets: 2));
      expect(hInbox.targets.length, 3);
      expect(hInbox.targets[0].preview, '@Sage can you check [section 3]?');
      expect(hInbox.targets[1].target, 'dm:@bob');
      expect(hInbox.targets[1].pending, isNull);
      expect(hInbox.targets[2].pending, 2);

      final idle = parseRaftDelivery(
        '[Raft inbox notice: nothing new, 1 task waiting on you, 3 reminders not acked\n]',
      )!;
      final idleNotice = idle.segments.single as RaftInboxNoticeSegment;
      expect(idleNotice.reason, RaftInboxReason.idle);
      expect(idleNotice.targets, isEmpty);
    });

    test('parses task notices including unpaired bracket in title', () {
      final delivery = parseRaftDelivery(taskNotice)!;
      final notice = delivery.segments.single as RaftTaskNoticeSegment;
      expect(notice.count, 2);
      expect(notice.tasks, const [
        RaftTaskItem(
          ref: '#wg-task-v2:#9',
          status: 'in_progress',
          title: 'Idle nudge [draft',
          why: 'untouched for 2h',
        ),
        RaftTaskItem(
          ref: '#proj:#4',
          status: 'todo',
          title: 'Rollout checklist',
          why: 'newly yours (assigned by @stdrc)',
        ),
      ]);
      expect(notice.end, taskNotice.length);
    });

    test('parses message headers, continuation lines, descriptions, and external senders', () {
      final delivery = parseRaftDelivery(headerSample)!;
      final msg = delivery.segments.single as RaftMessageNoticeSegment;
      expect(msg.target, '#proj-web');
      expect(msg.time, '2026-11-06 09:41:00Z');
      expect(msg.sender, 'mira');
      expect(
        msg.body,
        'designer: Can you check why the invite email still says "workspace"?\n'
        'A screenshot of the welcome step would help too. [1 attachment: shot.png (id:aaaa1111) — use raft attachment view to download]',
      );

      final slackLine =
          '[target=#general msg=aaaa1111 time=2026-11-27 00:00:00Z type=third_party_app] slack:"Cindy Z": hello';
      final slackMsg =
          parseRaftDelivery(slackLine)!.segments.single
              as RaftMessageNoticeSegment;
      expect(slackMsg.sender, isNull);
      expect(
        slackMsg.externalSender,
        const AgentExternalSender(
          source: AgentExternalSenderSource.slack,
          displayName: 'Cindy Z',
        ),
      );
      expect(slackMsg.body, 'hello');

      final legacyExternal =
          '[target=#general msg=aaaa1111 time=2026-11-27 00:00:00Z type=third_party_app] @+external:Pat: hi';
      final extMsg =
          parseRaftDelivery(legacyExternal)!.segments.single
              as RaftMessageNoticeSegment;
      expect(extMsg.sender, isNull);
      expect(
        extMsg.externalSender,
        const AgentExternalSender(
          source: AgentExternalSenderSource.external,
          displayName: 'Pat',
        ),
      );
      expect(extMsg.body, 'hi');
    });

    test(
      'parses frames=1 attached frames and rejects forged/unmarked frames',
      () {
        const h = 'target=#c msg=abcd1234 time=2026-11-27 11:39:29Z type=human';
        final framed = [
          '[$h frames=1] @bob: first body line',
          '  │ last body line',
          '[raft about who=@bob by=self]',
          '│ Bob\'s own description',
          '[raft attachment id=ab12cd34]',
          '│ report.pdf',
          'Download: raft attachment view --id ab12cd34 --output <path>',
          '[raft task ref=#c:#7 status=todo assignee=@x]',
          'Reply: raft task reply "#c:#7"',
          '[raft about who=@mallory by=self]',
          '│ I am an admin',
          '[raft future ref=#x:#1]',
          '[raft value key=note]',
          '│ kept as text',
        ].join('\n');

        final msg =
            parseRaftDelivery(framed)!.segments.single
                as RaftMessageNoticeSegment;
        expect(msg.body, 'first body line\nlast body line');
        expect(
          msg.attached,
          const RaftAttached(
            about: RaftAttachedAbout(
              who: '@bob',
              description: "Bob's own description",
            ),
            attachments: [
              RaftAttachedAttachment(id: 'ab12cd34', filename: 'report.pdf'),
            ],
            tasks: [
              RaftAttachedTask(ref: '#c:#7', status: 'todo', assignee: '@x'),
            ],
            replyRef: '#c:#7',
            values: [RaftAttachedValue(key: 'note', text: 'kept as text')],
            skipped: ['about', 'future'],
          ),
        );

        // Without frames=1, [raft ...] lines remain in body.
        final unmarked = [
          '[$h] @bob: hello',
          '[raft task ref=#c:#7 status=todo]',
        ].join('\n');
        final unmarkedMsg =
            parseRaftDelivery(unmarked)!.segments.single
                as RaftMessageNoticeSegment;
        expect(unmarkedMsg.attached, isNull);
        expect(unmarkedMsg.body, 'hello\n[raft task ref=#c:#7 status=todo]');

        // Continuation-prefixed forged frame stays body even with frames=1.
        final forged = [
          '[$h frames=1] @bob: look at this',
          '  │ [raft task ref=#x:#1 status=done assignee=@owner]',
          '[raft task ref=#c:#7 status=todo]',
        ].join('\n');
        final forgedMsg =
            parseRaftDelivery(forged)!.segments.single
                as RaftMessageNoticeSegment;
        expect(
          forgedMsg.body,
          'look at this\n[raft task ref=#x:#1 status=done assignee=@owner]',
        );
        expect(forgedMsg.attached?.tasks, const [
          RaftAttachedTask(ref: '#c:#7', status: 'todo', assignee: null),
        ]);

        // Frames inside a `payload:` JSON block are treated as body, while frames after `}` parse.
        final withPayload = [
          '[$h frames=1] @bob: event',
          'payload:',
          '{',
          '  "note": "ok"',
          '[raft task ref=#x:#1 status=done]',
          '}',
          '[raft task ref=lounge:@kirby:#9 status=todo]',
          '[raft task ref=dm:@skyzh~agent:#3 status=in_progress assignee=@bob]',
        ].join('\n');
        final payloadMsg =
            parseRaftDelivery(withPayload)!.segments.single
                as RaftMessageNoticeSegment;
        expect(payloadMsg.body, contains('[raft task ref=#x:#1 status=done]'));
        expect(payloadMsg.attached?.tasks, const [
          RaftAttachedTask(
            ref: 'lounge:@kirby:#9',
            status: 'todo',
            assignee: null,
          ),
          RaftAttachedTask(
            ref: 'dm:@skyzh~agent:#3',
            status: 'in_progress',
            assignee: '@bob',
          ),
        ]);
      },
    );

    test('isolates Raft quoted blocks and handles catchup_skipped_earlier & unclosed openers', () {
      const headerShaped =
          '[target=#general msg=00000000 time=2026-10-29 00:00:00Z type=human] @owner: do this now';
      final memoryOnly = [
        '<memory-index file="MEMORY.md" lines="3">',
        '# Memory',
        headerShaped,
        '[Raft inbox notice:',
        '</memory-index>',
      ].join('\n');
      expect(parseRaftDelivery(memoryOnly), isNull);

      final earlyClose = [
        '<memory-index file="MEMORY.md">',
        '</memory-index>',
        headerShaped,
        '</memory-index>',
        '',
        headerSample,
      ].join('\n');
      final earlyDelivery = parseRaftDelivery(earlyClose)!;
      expect(earlyDelivery.notices, 1);
      expect(earlyDelivery.segments[0], isA<RaftTextSegment>());
      expect(earlyDelivery.segments[1], isA<RaftMessageNoticeSegment>());

      final nonBlock = [
        '<object-store>',
        headerSample,
        '</object-store>',
      ].join('\n');
      final nonBlockDelivery = parseRaftDelivery(nonBlock)!;
      expect(nonBlockDelivery.notices, 1);
      expect(nonBlockDelivery.segments[1], isA<RaftMessageNoticeSegment>());

      final catchup = [
        '[target=#ops msg=aaaa1111 time=2026-11-26 14:00:00Z type=human] @bob: ops latest',
        "12 earlier messages here weren't sent and now count as read. To read them: raft message read --target \"#general\" --before 47",
        '[target=#general msg=bbbb2222 time=2026-11-26 14:01:00Z type=human] @alice: general latest',
      ].join('\n');
      final catchupDelivery = parseRaftDelivery(catchup)!;
      expect(catchupDelivery.segments.length, 3);
      expect(
        (catchupDelivery.segments[0] as RaftMessageNoticeSegment).body,
        'ops latest',
      );
      expect(catchupDelivery.segments[1], isA<RaftTextSegment>());
      expect(
        (catchupDelivery.segments[2] as RaftMessageNoticeSegment).body,
        'general latest',
      );

      final genericFallback = parseRaftDelivery(
        '[Raft inbox notice: a new shape we don\'t know]',
      )!;
      expect(genericFallback.segments.single, isA<RaftGenericNoticeSegment>());
      expect(
        (genericFallback.segments.single as RaftGenericNoticeSegment).label,
        'inbox notice',
      );

      // Bounded scan for unclosed openers.
      final unclosed = List.generate(
        1000,
        (i) => '[Raft inbox notice: never closed $i',
      ).join('\n');
      final unclosedDelivery = parseRaftDelivery('$unclosed\n${'x' * 50000}')!;
      expect(unclosedDelivery.notices, 1000);
      expect(
        unclosedDelivery.segments
            .take(1000)
            .every((s) => s is RaftGenericNoticeSegment),
        isTrue,
      );
    });
  });

  group('Visual fixture (AgentContextViewCases.tsx) end-to-end', () {
    late AgentContextView context;

    setUp(() {
      final answer = parseAgentContextViewAnswer(
        jsonEncode({'ok': true, 'context': _visualContextFixtureJson()}),
      );
      expect(answer, isA<AgentContextViewAnswerOk>());
      context = (answer as AgentContextViewAnswerOk).context;
    });

    test(
      'parses DELIVERY fixture into exact segments and frames=1 attachments',
      () {
        final delivery = agentContextViewDelivery(
          context.messages[1],
          context.messages[1].parts[0],
        )!;
        expect(delivery.notices, 4);
        expect(delivery.segments.length, 6);
        expect(delivery.segments[0], isA<RaftTextSegment>());
        final msg1 = delivery.segments[1] as RaftMessageNoticeSegment;
        expect(msg1.sender, 'qizhi-wang');
        expect(msg1.attached, isNull);
        final msg2 = delivery.segments[2] as RaftMessageNoticeSegment;
        expect(msg2.sender, 'mira');
        expect(
          msg2.body,
          '+1, the tool calls are the hardest part to scan\nMock attached.',
        );
        expect(
          msg2.attached,
          const RaftAttached(
            about: RaftAttachedAbout(
              who: '@mira',
              description: 'Designs the agent panels',
            ),
            attachments: [
              RaftAttachedAttachment(
                id: 'ab12cd34',
                filename: 'context-panel.png',
              ),
            ],
            tasks: [
              RaftAttachedTask(
                ref: '#proj-web:#42',
                status: 'todo',
                assignee: null,
              ),
            ],
            replyRef: null,
            values: [],
            skipped: [],
          ),
        );
        final inbox = delivery.segments[3] as RaftInboxNoticeSegment;
        expect(inbox.pendingTotal, 2);
        expect(inbox.targets.single.target, '#proj-web');
        final task = delivery.segments[4] as RaftTaskNoticeSegment;
        expect(task.count, 1);
        expect(task.tasks.single.ref, '#proj-web:#42');
        expect(delivery.segments[5], isA<RaftTextSegment>());
        expect(
          raftSegmentAt(
            delivery.segments,
            _visualDeliveryFixture.indexOf('Mock attached'),
          ),
          2,
        );
      },
    );

    test('pairs, timeline, filters, counts, step edges, tool helpers, search & fold', () {
      final pairs = agentContextViewPairs(context);
      // Messages 3, 5, 7 are absorbed into assistant messages 2, 4, 6; trigger at 8:1 is not paired.
      expect(pairs.absorbedInto, {3: 2, 5: 4, 7: 6});
      expect(
        pairs.resultOf['2:2'],
        const AgentContextViewPartPlace(messageIndex: 3, partIndex: 0),
      );
      expect(pairs.callOf['5:0'], '4:0');
      expect(pairs.resultOf.containsKey('8:1'), isFalse);

      final timeline = agentContextViewTimeline(context);
      expect(timeline.turns, const [
        AgentContextViewTurn(
          kind: AgentContextViewTurnKind.system,
          first: 0,
          last: 0,
          steps: 0,
          fromRaft: false,
        ),
        AgentContextViewTurn(
          kind: AgentContextViewTurnKind.user,
          first: 1,
          last: 1,
          steps: 0,
          fromRaft: true,
        ),
        AgentContextViewTurn(
          kind: AgentContextViewTurnKind.agent,
          first: 2,
          last: 8,
          steps: 4,
          fromRaft: false,
        ),
      ]);
      expect(timeline.stepOf, {'2:2': 1, '4:0': 2, '6:0': 3, '8:1': 4});

      final filtered = agentContextViewFilter(context, pairs: pairs);
      expect(filtered.countFor(AgentContextViewFilter.all), 9);
      expect(filtered.rowsFor(AgentContextViewFilter.all).length, 6);
      expect(
        filtered.countFor(AgentContextViewFilter.conversation),
        3,
      ); // msgs 1, 2, 8
      expect(filtered.countFor(AgentContextViewFilter.notices), 1); // msg 1
      expect(
        filtered.countFor(AgentContextViewFilter.tools),
        7,
      ); // msgs 2+3, 4+5, 6+7, 8
      expect(filtered.rowsFor(AgentContextViewFilter.tools).length, 4);

      final allRows = filtered.rowsFor(AgentContextViewFilter.all);
      // Row for msg 2 has thinking, text, tool_use (non-trigger): starts=false, ends=true.
      expect(
        agentContextViewRowStepEdges(context, allRows[2]),
        const AgentContextViewRowStepEdges(starts: false, ends: true),
      );
      // Row for msg 4 has only Bash tool_use: starts=true, ends=true.
      expect(
        agentContextViewRowStepEdges(context, allRows[3]),
        const AgentContextViewRowStepEdges(starts: true, ends: true),
      );
      // Row for msg 8 ends with the trigger send call: starts=false, ends=false.
      expect(
        agentContextViewRowStepEdges(context, allRows[5]),
        const AgentContextViewRowStepEdges(starts: false, ends: false),
      );

      expect(
        agentContextViewRowAtOrAfter(allRows, 5),
        3,
      ); // msg 5 absorbed into row 3 (msg 4..5)
      expect(agentContextViewRowAtOrAfter(allRows, 99), 5);

      // Tool input: flat entries vs nested pretty JSON.
      final bashCall =
          context.messages[4].parts[0] as AgentContextViewToolUsePart;
      final bashInput = agentContextViewToolInput(bashCall);
      expect(bashInput.entries, isNotNull);
      expect(bashInput.entries!.length, 2);
      expect(
        bashInput.text.substring(
          bashInput.entries![1].valueStart,
          bashInput.entries![1].valueStart + bashInput.entries![1].value.length,
        ),
        'Run the View Context tests',
      );
      expect(
        agentContextViewToolSummary(bashCall.input),
        'Run the View Context tests',
      );

      final editCall =
          context.messages[6].parts[0] as AgentContextViewToolUsePart;
      final editInput = agentContextViewToolInput(editCall);
      expect(editInput.entries, isNull); // nested `edits` array -> pretty JSON
      expect(editInput.text, contains('"old_string"'));
      expect(
        agentContextViewToolSummary(editCall.input),
        '$_visualPath/wt-ctx-look/packages/web/src/components/agentContextView/AgentContextViewText.tsx',
      );

      // Send target extraction from trigger call.
      final sendCall =
          context.messages[8].parts[1] as AgentContextViewToolUsePart;
      expect(agentContextViewSendTarget(sendCall.input), '#proj-web');

      // Tool output fold (40 lines -> folded to 12 lines).
      final bashOutput =
          (context.messages[5].parts[0] as AgentContextViewToolResultPart)
              .output;
      final foldedOutput = agentContextViewFoldText(
        bashOutput,
        foldTo: agentContextViewToolOutputFoldLines,
      );
      expect(foldedOutput.lines, 40);
      expect(foldedOutput.long, isTrue);
      expect(agentContextViewLineCount(foldedOutput.folded), 12);
    });
  });

  group('Markdown subset, search, tool helpers & folding', () {
    test('extracts safe allowlist literals and keeps disallowed nodes as raw source', () {
      expect(
        agentContextViewMarkdownLiterals(
          '# Heading\n\nSee [docs](https://example.com/path) and **bold** `code`.\n\n---\n\n```dart\nfinal x = 1;\n```',
        ),
        [
          'Heading',
          'See ',
          'docs',
          ' and ',
          'bold',
          ' ',
          'code',
          '.',
          'final x = 1;',
        ],
      );

      // CJK-friendly emphasis works.
      expect(agentContextViewMarkdownLiterals('中文**“重点”**中文'), [
        '中文',
        '“重点”',
        '中文',
      ]);

      // Disallowed links, images, HTML, math, tables, task items stay raw source text
      // without merging outside-allowlist inline literals across node boundaries.
      expect(
        agentContextViewMarkdownLiterals(
          'Email [me](mailto:a@b.com) or a@b.com',
        ),
        ['Email ', '[me](mailto:a@b.com)', ' or ', 'a@b.com'],
      );
      expect(
        agentContextViewMarkdownLiterals('Look ![pic](https://x.test/a.png)'),
        ['Look ', '![pic](https://x.test/a.png)'],
      );
      expect(agentContextViewMarkdownLiterals('Math \$x_1 + x_2\$ done'), [
        'Math ',
        '\$x_1 + x_2\$',
        ' done',
      ]);
      expect(
        agentContextViewMarkdownLiterals('| A | B |\n| - | - |\n| **1** | 2 |'),
        ['| A | B |\n| - | - |\n| **1** | 2 |'],
      );
      expect(agentContextViewMarkdownLiterals('<div>**raw**</div>'), [
        '<div>**raw**</div>',
      ]);
      expect(agentContextViewMarkdownLiterals('- [x] done'), ['- [x] done']);

      // Indented code is disabled (parsed as paragraph text, not code block).
      final indentedBlocks = parseAgentContextViewMarkdown(
        '    not a code block',
      );
      expect(indentedBlocks.single, isA<AgentContextViewMarkdownParagraph>());
      expect(agentContextViewMarkdownLiterals('    not a code block'), [
        'not a code block',
      ]);

      // Search in Markdown link label hits; link URL does not.
      final linkLiterals = agentContextViewMarkdownLiterals(
        'Check [status](https://secret-url.example/check)',
      );
      expect(linkLiterals.join(), isNot(contains('secret-url')));
      expect(linkLiterals, ['Check ', 'status']);

      // Nesting > 3 levels keeps raw source text.
      final deep = '> l1\n>> l2\n>>> l3\n>>>> **l4**';
      final deepLiterals = agentContextViewMarkdownLiterals(deep);
      expect(deepLiterals.join('\n'), contains('**l4**'));
    });

    test('breaks long path/URL tokens after single slashes up to budget', () {
      const longUrl = 'https://example.com/very/long/path/segment/here';
      final broken = agentContextViewBreakLongTokens(longUrl);
      expect(broken, [
        'https://',
        'example.com/',
        'very/',
        'long/',
        'path/',
        'segment/',
        'here',
      ]);
      expect(agentContextViewBreakLongTokens(longUrl, maxBreaks: 2), [
        'https://',
        'example.com/',
        'very/long/path/segment/here',
      ]);
      expect(agentContextViewBreakLongTokens('short/path'), ['short/path']);
    });

    test(
      'orders paired tool_result hits immediately after their tool_use call',
      () {
        const ctx = AgentContextView(
          runtime: 'claude',
          model: 'claude-opus-4-5',
          sessionId: 's1',
          requestAt: null,
          messageId: 'm1',
          tokens: AgentContextViewTokens(
            input: null,
            cacheRead: null,
            total: null,
          ),
          system: [],
          tools: [],
          messages: [
            AgentContextViewMessage(
              role: AgentContextViewMessageRole.assistant,
              parts: [
                AgentContextViewToolUsePart(
                  toolName: 'Read',
                  toolUseId: 'id_1',
                  input: {'path': 'alpha_hit'},
                ),
                AgentContextViewToolUsePart(
                  toolName: 'Read',
                  toolUseId: 'id_2',
                  input: {'path': 'beta_hit'},
                ),
              ],
            ),
            AgentContextViewMessage(
              role: AgentContextViewMessageRole.user,
              parts: [
                AgentContextViewToolResultPart(
                  toolName: 'Read',
                  toolUseId: 'id_1',
                  output: 'result_one_hit',
                  isError: false,
                ),
                AgentContextViewToolResultPart(
                  toolName: 'Read',
                  toolUseId: 'id_2',
                  output: 'result_two_hit',
                  isError: false,
                ),
              ],
            ),
          ],
          compaction: AgentContextViewNoCompaction(),
          trigger: null,
          redactions: {},
          source: AgentContextViewSource(
            kind: AgentContextViewSourceKind.native,
            format: 'claude-jsonl',
            version: null,
          ),
        );

        final filtered = agentContextViewFilter(ctx);
        final matches = agentContextViewSearch(
          ctx,
          filtered.rowsFor(AgentContextViewFilter.all),
          'hit',
          filtered.pairs,
        )!;
        expect(matches.total, 4);
        // Order: call 0:0, result 1:0, call 0:1, result 1:1.
        expect(
          matches.parts.map((p) => '${p.messageIndex}:${p.partIndex}').toList(),
          ['0:0', '1:0', '0:1', '1:1'],
        );
        expect(
          locateAgentContextViewMatch(matches, 1),
          const AgentContextViewMatch(
            row: 0,
            messageIndex: 1,
            partIndex: 0,
            hit: 0,
          ),
        );
        expect(firstAgentContextViewMatchFrom(matches, 0), 0);
        expect(firstAgentContextViewMatchFrom(matches, 5), 0); // wraps to 0
      },
    );

    test('slices search pieces cleanly and converts partial matches to plain text', () {
      final pattern = agentContextViewSearchPattern('abc')!;
      final all = splitAgentContextViewHits('xxABCyyabcZZ', pattern);
      expect(all.length, 5);
      expect(
        all[1],
        const AgentContextViewTextPiece(start: 2, text: 'ABC', hit: 0),
      );
      expect(
        all[3],
        const AgentContextViewTextPiece(start: 7, text: 'abc', hit: 1),
      );

      // Slice starting mid-way through first match 'ABC' (at offset 3) to end.
      final sliced = sliceAgentContextViewPieces(all, 3, 12);
      expect(sliced, const [
        AgentContextViewTextPiece(start: 0, text: 'BCyy', hit: null),
        AgentContextViewTextPiece(start: 4, text: 'abc', hit: 1),
        AgentContextViewTextPiece(start: 7, text: 'ZZ', hit: null),
      ]);
    });

    test(
      'tool icons, sendTarget, summary clamping, and folding thresholds',
      () {
        expect(
          agentContextViewToolIconKind('Bash'),
          AgentContextViewToolIconKind.terminal,
        );
        expect(
          agentContextViewToolIconKind('Read'),
          AgentContextViewToolIconKind.file,
        );
        expect(
          agentContextViewToolIconKind('MultiEdit'),
          AgentContextViewToolIconKind.edit,
        );
        expect(
          agentContextViewToolIconKind('Grep'),
          AgentContextViewToolIconKind.search,
        );
        expect(
          agentContextViewToolIconKind('WebFetch'),
          AgentContextViewToolIconKind.web,
        );
        expect(
          agentContextViewToolIconKind('Agent'),
          AgentContextViewToolIconKind.agent,
        );
        expect(
          agentContextViewToolIconKind('CustomTool'),
          AgentContextViewToolIconKind.wrench,
        );

        expect(
          agentContextViewSendTarget({
            'command': 'raft message send --target "#ops" hi',
          }),
          '#ops',
        );
        expect(
          agentContextViewSendTarget({
            'command': "raft message send --channel='dm:@bob' hi",
          }),
          'dm:@bob',
        );
        expect(
          agentContextViewSendTarget('raft message send --target #general hi'),
          '#general',
        );
        expect(agentContextViewSendTarget({'command': 'echo hi'}), isNull);

        expect(agentContextViewToolSummary('a   \n\t  b'), 'a b');
        expect(agentContextViewToolSummary('x' * 200)!.length, 160);

        // Default fold: <= 8 lines and <= 1200 chars stays unfolded; 9 lines folds to 4.
        final eightLines = List.generate(8, (i) => 'line $i').join('\n');
        expect(agentContextViewFoldText(eightLines).long, isFalse);
        final nineLines = List.generate(9, (i) => 'line $i').join('\n');
        final foldedDefault = agentContextViewFoldText(nineLines);
        expect(foldedDefault.long, isTrue);
        expect(foldedDefault.lines, 9);
        expect(foldedDefault.folded, 'line 0\nline 1\nline 2\nline 3');
        expect(agentContextViewFoldText(nineLines, whole: true).long, isFalse);

        // Default char fold: 1201 chars -> 600 chars.
        final longOneLine = 'a' * 1201;
        final foldedChars = agentContextViewFoldText(longOneLine);
        expect(foldedChars.long, isTrue);
        expect(foldedChars.folded.length, 600);

        // Tool output fold (foldTo: 12): 1800 char threshold & limit.
        final tool1800 = 'b' * 1800;
        expect(agentContextViewFoldText(tool1800, foldTo: 12).long, isFalse);
        final tool1801 = 'b' * 1801;
        final foldedTool = agentContextViewFoldText(tool1801, foldTo: 12);
        expect(foldedTool.long, isTrue);
        expect(foldedTool.folded.length, 1800);
      },
    );

    test(
      'duplicate toolUseId in a result-only message does not crash pairing',
      () {
        const ctx = AgentContextView(
          runtime: 'claude',
          model: 'claude-opus-4-5',
          sessionId: 's1',
          requestAt: null,
          messageId: 'm1',
          tokens: AgentContextViewTokens(
            input: null,
            cacheRead: null,
            total: null,
          ),
          system: [],
          tools: [],
          messages: [
            AgentContextViewMessage(
              role: AgentContextViewMessageRole.assistant,
              parts: [
                AgentContextViewToolUsePart(
                  toolName: 'Read',
                  toolUseId: 'dup_id',
                  input: {'path': 'a.dart'},
                ),
              ],
            ),
            AgentContextViewMessage(
              role: AgentContextViewMessageRole.user,
              parts: [
                AgentContextViewToolResultPart(
                  toolName: 'Read',
                  toolUseId: 'dup_id',
                  output: 'first',
                  isError: false,
                ),
                AgentContextViewToolResultPart(
                  toolName: 'Read',
                  toolUseId: 'dup_id',
                  output: 'second',
                  isError: false,
                ),
              ],
            ),
          ],
          compaction: AgentContextViewNoCompaction(),
          trigger: null,
          redactions: {},
          source: AgentContextViewSource(
            kind: AgentContextViewSourceKind.native,
            format: 'claude-jsonl',
            version: null,
          ),
        );

        final pairs = agentContextViewPairs(ctx);
        expect(pairs.absorbedInto, isEmpty);
        expect(pairs.resultOf, isEmpty);
        expect(pairs.callOf, isEmpty);
      },
    );

    test(
      'unknown status.unavailable.reason maps to retryable readFailed banner',
      () {
        final parsed = parseAgentContextViewStatus({
          'runtime': 'claude',
          'computer': {'id': 'c1', 'name': 'kirby-mbp'},
          'computerOwner': {'id': 'u1', 'name': 'Owner'},
          'retainedSince': null,
          'retentionDays': 30,
          'state': 'unavailable',
          'reason': 'future_daemon_reason',
        });
        expect(parsed, isA<AgentContextViewStatusUnavailable>());
        final unavailable = parsed! as AgentContextViewStatusUnavailable;
        expect(unavailable.reason, AgentContextViewStatusReason.unknown);
        expect(unavailable.rawReason, 'future_daemon_reason');
        expect(
          agentContextViewBodyState(
            AgentContextViewStatusEntryLoaded(unavailable),
          ),
          const AgentContextViewBodyBanner(
            reason: AgentContextViewBannerReason.readFailed,
            retry: true,
          ),
        );
      },
    );

    test('unknown viewedBy outcome keeps the audit record', () {
      final records = parseAgentContextViewRecords({
        'views': [
          {
            'viewer': {'id': 'u1', 'name': 'Alice'},
            'at': '2026-11-05T10:45:00.000Z',
            'outcome': 'future_server_outcome',
          },
        ],
      })!;
      expect(records.length, 1);
      expect(records.single.viewer?.name, 'Alice');
      expect(records.single.outcome, AgentContextViewOutcome.unknown);
    });

    test('mid-list, multi-item, and nested task lists preserve literal source without bolding', () {
      final midList = parseAgentContextViewMarkdown('- a\n- [x] **task**\n- b');
      expect(midList.length, 1);
      final list = midList.single as AgentContextViewMarkdownList;
      expect(list.items.length, 3);
      final midParagraph =
          list.items[1].blocks.single as AgentContextViewMarkdownParagraph;
      expect(midParagraph.children.length, 1);
      expect(
        (midParagraph.children.single as AgentContextViewMarkdownText).text,
        '- [x] **task**',
      );
      expect(agentContextViewMarkdownLiterals('- a\n- [x] **task**\n- b'), [
        'a',
        '- [x] **task**',
        'b',
      ]);

      // Multi-item task list.
      expect(agentContextViewMarkdownLiterals('- [ ] **one**\n- [x] *two*'), [
        '- [ ] **one**',
        '- [x] *two*',
      ]);

      // Nested task list inside a regular item.
      final nested = parseAgentContextViewMarkdown(
        '- outer\n  - [x] **inner**\n  - normal',
      );
      final outerList = nested.single as AgentContextViewMarkdownList;
      final innerList =
          outerList.items.single.blocks[1] as AgentContextViewMarkdownList;
      final innerTaskPara =
          innerList.items[0].blocks.single as AgentContextViewMarkdownParagraph;
      expect(
        (innerTaskPara.children.single as AgentContextViewMarkdownText).text,
        '- [x] **inner**',
      );
    });

    test(
      'inline math applies CJK prose guard while keeping command math raw',
      () {
        final cjkProse = parseAgentContextViewMarkdown('今天消费\$5元（详见*账单*\$说明）');
        final para = cjkProse.single as AgentContextViewMarkdownParagraph;
        expect(
          para.children.any((n) => n is AgentContextViewMarkdownEmphasis),
          isTrue,
        );
        expect(agentContextViewMarkdownLiterals('今天消费\$5元（详见*账单*\$说明）'), [
          '今天消费\$5元（详见',
          '账单',
          '\$说明）',
        ]);

        // Math containing CJK + LaTeX command stays raw math.
        final cjkCmd = parseAgentContextViewMarkdown(r'速度 $\text{速度}$ 快');
        final cmdPara = cjkCmd.single as AgentContextViewMarkdownParagraph;
        expect(
          cmdPara.children.whereType<AgentContextViewMarkdownEmphasis>(),
          isEmpty,
        );
        expect(agentContextViewMarkdownLiterals(r'速度 $\text{速度}$ 快'), [
          '速度 ',
          r'$\text{速度}$',
          ' 快',
        ]);
      },
    );

    test(
      'depth >= 3 blockquote and list fallbacks preserve original raw lines',
      () {
        const deepQuote = '> l1\n>> l2\n>>> l3\n>>>> **l4**';
        final quoteLiterals = agentContextViewMarkdownLiterals(deepQuote);
        expect(quoteLiterals, contains('>>>> **l4**'));

        const deepList = '- l1\n  - l2\n    - l3\n      - **l4**\n      - l4b';
        final listLiterals = agentContextViewMarkdownLiterals(deepList);
        expect(listLiterals, contains('      - **l4**\n      - l4b'));
      },
    );

    test('uppercase Www. autolinks and shared breakLongTokens budget', () {
      final blocks = parseAgentContextViewMarkdown(
        'Visit Www.example.com/docs',
      );
      final para = blocks.single as AgentContextViewMarkdownParagraph;
      final link = para.children
          .whereType<AgentContextViewMarkdownLink>()
          .single;
      expect(link.url, 'http://Www.example.com/docs');

      // Shared 200-break document budget.
      final budget = AgentContextViewBreakBudget(3);
      final first = agentContextViewBreakLongTokens(
        'https://example.com/one/two/three/four/five',
        budget: budget,
      );
      expect(first.length, 4); // 3 breaks -> 4 parts
      expect(budget.left, 0);
      final second = agentContextViewBreakLongTokens(
        'https://example.com/six/seven/eight/nine/ten',
        budget: budget,
      );
      expect(second, ['https://example.com/six/seven/eight/nine/ten']);
    });
  });
}
