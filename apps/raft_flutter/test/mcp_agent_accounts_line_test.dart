// W45-10-06: the account one of a member's own Agents uses for an MCP App, as
// one line's parts (Web 1.45 mcpAccountView.ts `mcpAgentAccountLine`,
// `mcpAgentAccountWho` and `mcpAgentAccountOwnerName`). Pure: no widget, no
// BuildContext; the words these parts become are covered by the member
// detail's widget tests.
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/managed_mcp_apps.dart';
import 'package:raft_flutter/data/mcp_agent_accounts.dart';

/// `myAgents` as `GET /mcp/apps/:id` sends it.
List<McpMyAgent> myAgents(List<Object?> rows) => McpMyAgent.parse(rows);

McpAccountLine lineOf(Object? account, {String? viewer = 'ada'}) =>
    mcpAgentAccountLine(
      myAgents([
        {'agentId': 'agent-ada', 'account': account},
      ]).single,
      viewerUserId: viewer,
    );

void main() {
  test('an agent with no account it can use has no who and no label', () {
    expect(lineOf(null), isA<McpNoAccountLine>());
  });

  test('a team account is "Team account · {label}"', () {
    expect(
      lineOf({
        'kind': 'shared',
        'connectionId': 'c-team',
        'name': 'Team Notion',
        'label': 'ops@acme.com',
      }),
      isA<McpAccountWhoLine>()
          .having((l) => l.who, 'who', McpAccountWho.team)
          .having((l) => l.label, 'label', 'ops@acme.com'),
    );
  });

  test("the viewer's own account is theirs, by owner id", () {
    expect(
      lineOf({
        'kind': 'personal',
        'connectionId': 'c-mine',
        'name': null,
        'label': 'me@acme.com',
        'ownerUserId': 'ada',
        'ownerDisplayName': 'Ada',
      }),
      isA<McpAccountWhoLine>()
          .having((l) => l.who, 'who', McpAccountWho.mine)
          .having((l) => l.label, 'label', 'me@acme.com'),
    );
  });

  test("another person's account names its owner", () {
    expect(
      lineOf({
        'kind': 'personal',
        'name': null,
        'label': 'bob@acme.com',
        'ownerUserId': 'bob',
        'ownerDisplayName': 'Bob',
      }),
      isA<McpAccountWhoLine>()
          .having((l) => l.who, 'who', McpAccountWho.otherPerson)
          .having(
            (l) => l.owner,
            'owner',
            isA<McpAccountOwnerNamed>().having((o) => o.name, 'name', 'Bob'),
          ),
    );
  });

  test('a deleted owner is a former member, an unsent one just a member', () {
    McpAccountOwner owner(Map<String, Object?> account) =>
        (lineOf(account) as McpAccountWhoLine).owner;
    expect(
      owner({
        'kind': 'personal',
        'ownerUserId': 'gone',
        'ownerDisplayName': null,
      }),
      isA<McpAccountOwnerDeparted>(),
    );
    expect(
      owner({'kind': 'personal', 'ownerUserId': 'bob'}),
      isA<McpAccountOwnerUnnamed>(),
      reason: 'an older server sends no name; it never says they left',
    );
    expect(
      owner({
        'kind': 'personal',
        'ownerUserId': 'bob',
        'ownerDisplayName': '  ',
      }),
      isA<McpAccountOwnerUnnamed>(),
    );
  });

  test('a signed-out viewer never reads a personal account as theirs', () {
    expect(
      lineOf({
        'kind': 'personal',
        'ownerUserId': null,
        'ownerDisplayName': 'Ada',
      }, viewer: null),
      isA<McpAccountWhoLine>().having(
        (l) => l.who,
        'who',
        McpAccountWho.otherPerson,
      ),
    );
  });

  test('the label falls back to the name, then to nothing', () {
    String? label(Object? name, Object? value) =>
        (lineOf({'kind': 'shared', 'name': name, 'label': value})
                as McpAccountWhoLine)
            .label;
    expect(label('Team Notion', null), 'Team Notion');
    expect(label('Team Notion', '  '), 'Team Notion');
    expect(label(null, '  me@acme.com '), 'me@acme.com');
    expect(label(null, null), isNull);
  });

  test("the App view carries the viewer's own agents and their accounts", () {
    final app = ManagedMcpApp({
      'id': 'notion-app',
      'profile': {'name': 'Notion'},
      'server': {'authKind': 'oauth'},
      'connections': [
        {
          'id': 'c-mine',
          'name': null,
          'accountLabel': 'me@acme.com',
          'authKind': 'oauth',
          'status': 'needs_auth',
          'ownerKind': 'personal',
          'owner': {'userId': 'ada', 'departed': false, 'displayName': 'Ada'},
          'agents': [
            {'agentId': 'agent-ada', 'inExternalChannels': true},
          ],
        },
      ],
      'myAgents': [
        {
          'agentId': 'agent-ada',
          'account': {
            'kind': 'personal',
            'connectionId': 'c-mine',
            'label': 'me@acme.com',
            'ownerUserId': 'ada',
          },
        },
        {'agentId': 'agent-bea', 'account': null},
      ],
      'membersCanConnect': true,
      'personalAccounts': true,
      'viewer': {'canManage': false},
    });

    expect(app.myAgents.map((a) => a.agentId), ['agent-ada', 'agent-bea']);
    expect(app.myAgents.last.account, isNull);
    final row = app.connections.single;
    expect(row.who('ada'), McpAccountWho.mine);
    expect(row.who('bob'), McpAccountWho.otherPerson);
    expect(row.label, 'me@acme.com');
    expect(row.expired, isTrue, reason: 'needs_auth is a sign-in that ran out');
    expect(row.agents.single, (
      agentId: 'agent-ada',
      inExternalChannels: true,
    ));
  });

  test('an entry without an agent id is dropped, not guessed', () {
    expect(
      myAgents([
        {'account': null},
        {'agentId': 'agent-ada', 'account': null},
        'nonsense',
      ]).map((a) => a.agentId),
      ['agent-ada'],
    );
  });
}
