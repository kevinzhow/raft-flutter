// A panel notice with two actions must not cut its message off, or overflow,
// at a phone's width: the actions take a second line of their own instead.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

Widget host(
  double width,
  List<Widget> actions, {
  String message =
      "Couldn't finish connecting outside. Verifying history found 3 "
      "messages that didn't copy.",
}) => MaterialApp(
  theme: raftTheme(),
  home: Scaffold(
    body: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: width,
        child: RaftPanelNotice(
          content: (context, style) => Text(message, style: style),
          actions: actions,
        ),
      ),
    ),
  ),
);

RaftButton button(String label) => RaftButton(
  label: label,
  uiVariant: RaftButtonVariant.ghost,
  uiSize: RaftButtonSize.md,
  onPressed: () {},
);

void main() {
  testWidgets('two actions fit a 390px notice', (t) async {
    await t.pumpWidget(
      host(390, [button('Cancel connecting'), button('Retry')]),
    );
    await t.pump();
    expect(t.takeException(), isNull);
    expect(find.text('Cancel connecting'), findsOne);
    expect(find.text('Retry'), findsOne);
    // The message keeps room: it is not squeezed to nothing.
    expect(t.getSize(find.byType(Text).first).width, greaterThan(90));
  });

  testWidgets('two actions fit a 360px notice', (t) async {
    await t.pumpWidget(
      host(360, [button('Cancel connecting'), button('Retry')]),
    );
    await t.pump();
    expect(t.takeException(), isNull);
  });

  testWidgets('one action still sits beside the message on one line', (
    t,
  ) async {
    await t.pumpWidget(
      host(800, [button('View latest status')], message: 'Not confirmed yet.'),
    );
    await t.pump();
    expect(t.takeException(), isNull);
    final action = t.getRect(
      find.widgetWithText(RaftButton, 'View latest status'),
    );
    final text = t.getRect(find.byType(Text).first);
    expect(action.left, greaterThan(text.right));
    final withAction = t.getSize(find.byType(RaftPanelNotice)).height;
    await t.pumpWidget(host(800, const [], message: 'Not confirmed yet.'));
    await t.pump();
    expect(
      t.getSize(find.byType(RaftPanelNotice)).height,
      withAction,
      reason: 'one button adds no height',
    );
  });
}
