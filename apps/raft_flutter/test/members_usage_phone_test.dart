import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/desktop_directory_view.dart';
import 'package:raft_flutter/features/desktop_navigation_policy.dart';
import 'package:raft_ui/raft_ui.dart';

import 'message_presentation_test.dart' show MessageAdapter;
import 'support/close_support.dart' show frames;
import 'workspace_source_location_contract_test.dart' show pageFixture;

Future<List<DesktopContentTarget>> mountPhoneDirectory(
  WidgetTester tester,
  MessageAdapter api,
  WorkspaceController workspace, {
  Locale? locale,
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  api.routes['GET /servers/s1/members'] = (_) => [];
  final opened = <DesktopContentTarget>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme().copyWith(platform: TargetPlatform.iOS),
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ja'), Locale('zh')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: DesktopDirectoryView(
          controller: workspace,
          mobileRoot: true,
          onSelected: opened.add,
        ),
      ),
    ),
  );
  await frames(tester);
  return opened;
}

void _seedUsageRoutes(
  MessageAdapter api, {
  String alphaName = 'Alpha',
  void Function(String to, String yesterday)? onDates,
}) {
  api.routes['GET /agents'] = (_) => [
    {'id': 'a-beta', 'name': 'Beta', 'status': 'active'},
    {'id': 'a-alpha', 'name': alphaName, 'status': 'active'},
    {'id': 'a-idle', 'name': 'Zeta', 'status': 'active'},
  ];
  api.routes['GET /servers/s1/machines'] = (_) => {'machines': []};
  api.routes['POST /feature-flags/evaluate'] = (_) => {
    'evaluations': [
      {'key': 'agent_usage_v0', 'enabled': true},
    ],
  };
  api.routes['GET /servers/s1/agent-usage'] = (request) {
    final to = request.queryParameters['to'] as String;
    final day = DateTime.parse('${to}T00:00:00Z');
    final yesterday = day
        .subtract(const Duration(days: 1))
        .toIso8601String()
        .substring(0, 10);
    final prior = day
        .subtract(const Duration(days: 7))
        .toIso8601String()
        .substring(0, 10);
    onDates?.call(to, yesterday);
    return {
      'from': request.queryParameters['from'],
      'to': to,
      'as_of': '${to}T12:00:00Z',
      'agents': [
        {'agent_id': 'a-alpha', 'usage_reported': true},
        {'agent_id': 'a-beta', 'usage_reported': true},
        {'agent_id': 'a-idle', 'usage_reported': true},
      ],
      'rows': [
        {
          'agent_id': 'a-alpha',
          'day': to,
          'runtime': 'codex',
          'input_new': 2000,
          'output': 1000,
          'turns': 10,
        },
        {
          'agent_id': 'a-alpha',
          'day': yesterday,
          'runtime': 'codex',
          'input_new': 1000,
          'output': 500,
          'turns': 5,
        },
        {
          'agent_id': 'a-alpha',
          'day': prior,
          'runtime': 'codex',
          'input_new': 2000,
          'turns': 10,
        },
        {
          'agent_id': 'a-beta',
          'day': to,
          'runtime': 'claude',
          'input_new': 1000,
          'turns': 2,
        },
        {
          'agent_id': 'a-beta',
          'day': prior,
          'runtime': 'claude',
          'input_new': 2000,
          'turns': 2,
        },
      ],
    };
  };
}

void main() {
  testWidgets(
    'phone Members Usage renders segmented switch above body, summary period select, share bars, sort menu, and opens agent',
    (tester) async {
      final (workspace, api) = await pageFixture(tester, section: 'members');
      String? yesterday;
      _seedUsageRoutes(api, onDates: (_, y) => yesterday = y);
      await mountPhoneDirectory(tester, api, workspace);

      // Select Agents scope via mobile scope picker.
      await tester.tap(find.byKey(const ValueKey('members-scope-select')));
      await frames(tester);
      await tester.tap(find.text('Agents').hitTestable().last);
      await frames(tester);

      // Phone puts the Details / Usage segmented control over the list.
      expect(find.byKey(const ValueKey('members-view-switch')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('members-view-usage')));
      await frames(tester);

      // Summary card holds the period Select and omits the desktop cache-read switch and kinds list.
      final summary = find.byKey(const ValueKey('members-usage-summary'));
      expect(summary, findsOneWidget);
      expect(
        find.descendant(
          of: summary,
          matching: find.byKey(const ValueKey('agent-usage-period')),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('agent-usage-cache-reads')),
        findsNothing,
      );
      expect(find.text('Agents reporting'), findsNothing);
      expect(find.byKey(const ValueKey('members-usage-filter')), findsNothing);

      // Phone chart hides top single-line readout and displays kind totals in the legend,
      // updating when a specific day bar is tapped.
      expect(find.byKey(const ValueKey('agent-usage-readout')), findsNothing);
      expect(
        tester
            .widget<RaftCssText>(
              find.byKey(const ValueKey('agent-usage-legend-tokens-inputNew')),
            )
            .data,
        '4K',
      );
      expect(
        tester
            .widget<RaftCssText>(
              find.byKey(const ValueKey('agent-usage-legend-tokens-output')),
            )
            .data,
        '1.5K',
      );
      expect(yesterday, isNotNull);
      await tester.tap(find.byKey(ValueKey('agent-usage-day-$yesterday')));
      await frames(tester);
      expect(
        tester
            .widget<RaftCssText>(
              find.byKey(const ValueKey('agent-usage-legend-tokens-inputNew')),
            )
            .data,
        '1K',
      );
      expect(
        tester
            .widget<RaftCssText>(
              find.byKey(const ValueKey('agent-usage-legend-tokens-output')),
            )
            .data,
        '500',
      );
      // Tapping the same day again returns to the full period totals.
      await tester.tap(find.byKey(ValueKey('agent-usage-day-$yesterday')));
      await frames(tester);
      expect(
        tester
            .widget<RaftCssText>(
              find.byKey(const ValueKey('agent-usage-legend-tokens-inputNew')),
            )
            .data,
        '4K',
      );

      // Phone list shows list head, sort menu, share bars, and no-usage note.
      expect(
        find.byKey(const ValueKey('members-usage-list-head')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('members-usage-sort')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('members-usage-share-bar')),
        findsNWidgets(2),
      );
      expect(find.text('No usage yet'), findsOneWidget);

      // Default sort is Tokens descending: Alpha (3k) above Beta (1k) above Zeta (no data).
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('members-usage-row-a-alpha')))
            .dy,
        lessThan(
          tester
              .getTopLeft(
                find.byKey(const ValueKey('members-usage-row-a-beta')),
              )
              .dy,
        ),
      );
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('members-usage-row-a-beta')))
            .dy,
        lessThan(
          tester
              .getTopLeft(
                find.byKey(const ValueKey('members-usage-row-a-idle')),
              )
              .dy,
        ),
      );

      // Sort by Per turn descending: Beta (500/turn) moves above Alpha (300/turn).
      await tester.tap(find.byKey(const ValueKey('members-usage-sort')));
      await frames(tester);
      expect(
        find.byKey(const ValueKey('members-usage-sort-menu')),
        findsOneWidget,
      );
      await tester.tap(find.text('Per turn'));
      await frames(tester);
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('members-usage-row-a-beta')))
            .dy,
        lessThan(
          tester
              .getTopLeft(
                find.byKey(const ValueKey('members-usage-row-a-alpha')),
              )
              .dy,
        ),
      );
      expect(
        tester
            .widget<RaftPickerTriggerButton>(
              find.byKey(const ValueKey('members-usage-sort')),
            )
            .selected,
        isTrue,
      );

      // Sort by Name -> defaults to A to Z (Alpha, Beta, Zeta), then flip to Z to A.
      await tester.tap(find.byKey(const ValueKey('members-usage-sort')));
      await frames(tester);
      await tester.tap(find.text('Name'));
      await frames(tester);
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('members-usage-row-a-alpha')))
            .dy,
        lessThan(
          tester
              .getTopLeft(
                find.byKey(const ValueKey('members-usage-row-a-idle')),
              )
              .dy,
        ),
      );

      await tester.tap(find.byKey(const ValueKey('members-usage-sort')));
      await frames(tester);
      await tester.tap(find.text('Z to A'));
      await frames(tester);
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('members-usage-row-a-idle')))
            .dy,
        lessThan(
          tester
              .getTopLeft(
                find.byKey(const ValueKey('members-usage-row-a-alpha')),
              )
              .dy,
        ),
      );

      // Tapping a row opens that agent at its Usage tab.
      await tester.tap(find.byKey(const ValueKey('members-usage-row-a-alpha')));
      await frames(tester);
      expect(workspace.location.query('profile'), contains('a-alpha'));
      expect(workspace.location.query('agentTab'), 'usage');

      // Switching back to Details returns to the phone roster list cleanly.
      await tester.tap(find.byKey(const ValueKey('members-view-details')));
      await frames(tester);
      expect(
        find.byKey(const ValueKey('members-usage-list-head')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'phone Members Usage survives 390px at 2.0x text scale and translates in Japanese',
    (tester) async {
      final (workspace, api) = await pageFixture(tester, section: 'members');
      _seedUsageRoutes(api);
      await mountPhoneDirectory(
        tester,
        api,
        workspace,
        locale: const Locale('ja'),
        textScale: 2.0,
      );

      await tester.tap(find.byKey(const ValueKey('members-scope-select')));
      await frames(tester);
      await tester.tap(find.text('エージェント').hitTestable().last);
      await frames(tester);

      await tester.tap(find.byKey(const ValueKey('members-view-usage')));
      await frames(tester);

      // Japanese catalog translates the new phone heading & sort strings.
      expect(find.text('3 agents you can see'), findsNothing);
      final sortButton = find.byKey(const ValueKey('members-usage-sort'));
      await tester.scrollUntilVisible(
        sortButton,
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('agent-usage-tab')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await frames(tester);
      await tester.tap(sortButton);
      await frames(tester);
      expect(find.text('Change in tokens'), findsNothing);
      expect(find.text('Highest first'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'phone usage row lets long agent names use full available width beside trailing tokens',
    (tester) async {
      const longName =
          'VeryLongPhoneUsageAgentDisplayNameThatShouldFillAvailableWidth';
      final (workspace, api) = await pageFixture(tester, section: 'members');
      _seedUsageRoutes(api, alphaName: longName);
      await mountPhoneDirectory(tester, api, workspace);

      await tester.tap(find.byKey(const ValueKey('members-scope-select')));
      await frames(tester);
      await tester.tap(find.text('Agents').hitTestable().last);
      await frames(tester);

      await tester.tap(find.byKey(const ValueKey('members-view-usage')));
      await frames(tester);

      final titleRect = tester.getRect(find.text(longName));
      final tokensRect = tester.getRect(
        find.byKey(const ValueKey('members-usage-tokens-a-alpha')),
      );
      expect(titleRect.width, greaterThan(220));
      expect(tokensRect.left - titleRect.right, lessThanOrEqualTo(16));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
