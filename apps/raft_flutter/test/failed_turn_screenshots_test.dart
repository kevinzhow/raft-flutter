import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/failed_turn_line.dart';
import 'package:raft_ui/raft_ui.dart';

import '../../../tool/testing/system_fonts.dart';
import 'failed_turn_copy_test.dart' show notice;

FailedTurnRow row(FailedTurnNotice n) => FailedTurnRow(
  notice: n,
  agent: RaftWorkingAgent(
    id: n.agentId,
    name: n.agentId == 'a1' ? 'Niko' : 'Kirby',
    text: '',
    avatar: RaftAvatarContent(
      name: 'Niko',
      kind: RaftAvatarContentKind.agent,
      pixelKey: n.agentId,
    ),
  ),
);

void main() {
  setUpAll(() async {
    for (final family in [
      'SpaceGrotesk',
      'SpaceMono',
      'Inter',
      'Geist',
      'GeistMono',
    ]) {
      final data = await rootBundle.load(
        'packages/raft_ui/assets/fonts/$family.ttf',
      );
      await (FontLoader(
        'packages/raft_ui/$family',
      )..addFont(Future.value(data))).load();
    }
    final cjk = FontLoader('Noto Sans CJK JP');
    for (final file in cjkTestFonts()) {
      cjk.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    }
    await cjk.load();
  });
  for (final dark in [false, true]) {
    for (final chinese in [false, true]) {
      for (final width in [390.0, 856.0]) {
        testWidgets(
          'review screenshot ${dark ? 'dark' : 'light'} ${chinese ? 'zh' : 'en'} $width',
          (t) async {
            t.view.physicalSize = Size(width, 320);
            t.view.devicePixelRatio = 1;
            addTearDown(t.view.resetPhysicalSize);
            addTearDown(t.view.resetDevicePixelRatio);
            final key = GlobalKey();
            await t.pumpWidget(
              MaterialApp(
                locale: Locale(chinese ? 'zh' : 'en'),
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                supportedLocales: const [Locale('en'), Locale('zh')],
                theme: raftTheme(dark: dark).copyWith(
                  platform: width == 390
                      ? TargetPlatform.android
                      : TargetPlatform.linux,
                ),
                home: Scaffold(
                  body: RepaintBoundary(
                    key: key,
                    child: ColoredBox(
                      color: raftTheme(dark: dark).scaffoldBackgroundColor,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          FailedTurnLine(
                            rows: [
                              row(
                                notice(
                                  FailedTurnClass.inputTooLarge,
                                  manager: true,
                                ),
                              ),
                            ],
                            onAction: (_, _) {},
                          ),
                          const SizedBox(height: 16),
                          FailedTurnLine(
                            rows: [
                              row(notice(FailedTurnClass.runtime, retry: true)),
                              row(
                                notice(
                                  FailedTurnClass.auth,
                                  manager: true,
                                  id: 'a2',
                                ),
                              ),
                            ],
                            onAction: (_, _) {},
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
            await t.pumpAndSettle();
            expect(t.takeException(), isNull);
            if (chinese) {
              expect(find.text('重置会话'), findsOneWidget);
              expect(find.text('2 个 Agent 没能回复'), findsOneWidget);
            }
            final out = Platform.environment['FAILED_TURN_SHOTS'];
            if (out != null) {
              final boundary =
                  key.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary;
              await t.runAsync(() async {
                final img = await boundary.toImage();
                final bytes = await img.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                img.dispose();
                await File(
                  '$out/${dark ? 'dark' : 'light'}-${chinese ? 'zh' : 'en'}-${width.toInt()}.png',
                ).writeAsBytes(bytes!.buffer.asUint8List());
              });
            }
            await t.pumpWidget(const SizedBox());
          },
        );
      }
    }
  }
}
