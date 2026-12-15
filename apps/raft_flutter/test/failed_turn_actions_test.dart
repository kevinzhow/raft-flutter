import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/data/failed_turn_store.dart';
import 'package:raft_flutter/features/failed_turn_actions.dart';
import 'package:raft_flutter/features/failed_turn_line.dart';
import 'package:raft_flutter/features/failed_turn_localization.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'failed_turn_host_test.dart' show HostClient;
import 'failed_turn_copy_test.dart' show notice;
import 'failed_turn_line_test.dart' show row;

void main() {
  for (final refusal in [
    null,
    FailedTurnRetryRefusal.computerOffline,
    FailedTurnRetryRefusal.rateLimited,
  ]) {
    testWidgets('production Retry action $refusal shows Web feedback', (
      t,
    ) async {
      final api = HostClient(true);
      final w = WorkspaceController(api)
        ..server = RaftRecord({'id': 's1', 'role': 'owner'});
      addTearDown(w.dispose);
      addTearDown(api.dispose);
      final n = notice(FailedTurnClass.runtime, retry: true);
      final pending = Completer<void>();
      final store = FailedTurnStore(
        events: const Stream.empty(),
        readNotices: (_) async => [n],
        readDetail: (_, _) async => null,
        sendRetry: (_) => pending.future,
      );
      final stop = store.watch((channelId: 'c1', parentMessageId: null));
      addTearDown(stop);
      addTearDown(store.dispose);
      await t.pump();
      final toasts = RaftToastController();
      addTearDown(toasts.dispose);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          builder: (c, child) =>
              RaftToastHost(controller: toasts, child: child!),
          home: Scaffold(
            body: ListenableBuilder(
              listenable: store,
              builder: (context, _) => FailedTurnLine(
                rows: [
                  for (final held in store.notices((
                    channelId: 'c1',
                    parentMessageId: null,
                  )))
                    row(held.notice, retrying: store.isRetrying(n.turnId)),
                ],
                onAction: (r, a) =>
                    unawaited(runFailedTurnAction(context, w, store, r, a)),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Retry'));
      await t.pump();
      expect(find.text('Retrying…'), findsOneWidget);
      if (refusal == null) {
        pending.complete();
      } else {
        pending.completeError(FailedTurnRetryException(refusal));
      }
      await t.pump();
      expect(toasts.title, switch (refusal) {
        FailedTurnRetryRefusal.computerOffline =>
          "Niko's computer is offline. Retry once it's back.",
        FailedTurnRetryRefusal.rateLimited => 'Niko was retried several times just now. Try again in a few minutes.',
        _ => null,
      });
      expect(
        find.text('Retry'),
        refusal == null ? findsNothing : findsOneWidget,
      );
      toasts.clear();
      await t.pumpWidget(const SizedBox());
    });
  }
  for (final (locale, reason, days) in [
    (const Locale('es'), 'algo salió mal', '2 d'),
    (const Locale('pt', 'BR'), 'algo deu errado', '2 d'),
    (const Locale('ru'), 'что-то пошло не так', '2 д'),
    (const Locale('ko'), '문제가 발생했어요', '2일'),
    (const Locale('ja'), '問題が発生しました', '2 日'),
    (const Locale('zh', 'TW'), '出了點問題', '2 天'),
  ]) {
    testWidgets('scoped Web translation ${locale.toLanguageTag()}', (t) async {
      late BuildContext context;
      await t.pumpWidget(
        MaterialApp(
          locale: locale,
          supportedLocales: [locale],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(failedTurnText(context, 'something went wrong', {}), reason);
      expect(failedTurnText(context, '{count}d', {'count': 2}), days);
    });
  }
}
