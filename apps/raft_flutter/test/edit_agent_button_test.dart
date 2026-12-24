import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/edit_agent_button.dart';
import 'package:raft_ui/raft_ui.dart';

Widget _host(Widget child, {RaftInteraction? interaction}) => MaterialApp(
  theme: raftTheme(),
  builder: (context, inner) => RaftInteractionScope(
    interaction: interaction ?? RaftInteraction.pointerMode,
    child: inner!,
  ),
  home: Scaffold(
    body: Center(child: SizedBox(width: 300, height: 60, child: child)),
  ),
);

double _opacity(WidgetTester tester, String buttonKey) => tester
    .widget<Opacity>(
      find
          .ancestor(
            of: find.byKey(Key(buttonKey)),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

void main() {
  group('canEditAgentRuntimeConfig', () {
    Map<String, dynamic> agent([Map<String, dynamic> extra = const {}]) => {
      'id': 'a1',
      'name': 'alpha',
      'runtime': 'claude',
      ...extra,
    };

    test('requires editAgents or being the creator', () {
      expect(
        canEditAgentRuntimeConfig(
          agent(),
          currentUserId: 'u1',
          currentServerId: 's1',
          editAgents: true,
        ),
        isTrue,
      );
      expect(
        canEditAgentRuntimeConfig(
          agent(),
          currentUserId: 'u1',
          currentServerId: 's1',
          editAgents: false,
        ),
        isFalse,
      );
      expect(
        canEditAgentRuntimeConfig(
          agent({'creatorType': 'user', 'creatorId': 'u1'}),
          currentUserId: 'u1',
          currentServerId: 's1',
          editAgents: false,
        ),
        isTrue,
      );
    });

    test('never edges that cannot edit runtime config', () {
      bool check(Map<String, dynamic> value) => canEditAgentRuntimeConfig(
        value,
        currentUserId: 'u1',
        currentServerId: 's1',
        editAgents: true,
      );
      expect(check(agent({'deletedAt': '2026-12-01T00:00:00Z'})), isFalse);
      expect(check(agent({'managedByAppInstallId': 'i1'})), isFalse);
      expect(check(agent({'external': true})), isFalse);
      expect(check(agent({'runtime': 'external'})), isFalse);
      // A bounded public projection (another server's agent, or a summary).
      expect(check(agent({'serverId': 's2'})), isFalse);
      expect(check(agent({'profileProjection': 'channel_summary'})), isFalse);
    });
  });

  testWidgets('with a mouse Edit agent shows while the row is hovered', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const MemberEditOverlay(
          alignment: Alignment.centerRight,
          button: SizedBox(key: Key('edit'), width: 32, height: 32),
          child: ColoredBox(color: Color(0xFFEEEEEE)),
        ),
      ),
    );
    expect(_opacity(tester, 'edit'), 0);
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(find.byType(MemberEditOverlay)));
    await tester.pump();
    expect(_opacity(tester, 'edit'), 1);
    await gesture.moveTo(Offset.zero);
    await tester.pump();
    expect(_opacity(tester, 'edit'), 0);
  });

  testWidgets('by touch Edit agent is always there', (tester) async {
    await tester.pumpWidget(
      _host(
        const MemberEditOverlay(
          alignment: Alignment.bottomRight,
          button: SizedBox(key: Key('edit'), width: 32, height: 32),
          child: ColoredBox(color: Color(0xFFEEEEEE)),
        ),
        interaction: RaftInteraction.touchMode,
      ),
    );
    expect(_opacity(tester, 'edit'), 1);
  });
}
