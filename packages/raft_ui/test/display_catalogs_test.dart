import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart'
    show raftChinese, raftDisplayLanguages, raftText;
import 'package:raft_ui/src/l10n/display_catalogs.g.dart'
    show displayCatalog, displayColumns;

import 'support/display_english_fallbacks.g.dart';

void main() {
  testWidgets('Japanese Drafts help keeps its Flutter translation', (
    tester,
  ) async {
    const source =
        "A message you start and don't send waits here, from any conversation.";
    await tester.pumpWidget(
      Localizations(
        locale: const Locale('ja'),
        delegates: const [DefaultWidgetsLocalizations.delegate],
        child: Builder(builder: (context) => Text(raftText(context, source))),
      ),
      phase: EnginePhase.build,
    );

    final message = tester.widget<Text>(find.byType(Text)).data;
    // Release the test view without mounting another render object.
    tester.binding.attachToBuildOwner(const RootWidget());
    await tester.pump();

    expect(message, 'どの会話でも、書きかけで送っていないメッセージはここに残ります。');
  });

  test('each display catalog translates or lists every English source key', () {
    final catalogKeys = raftChinese.keys.toSet();
    expect(
      displayColumns.keys,
      raftDisplayLanguages.keys.where(
        (language) => language != 'en' && language != 'zh-cn',
      ),
    );
    for (final MapEntry(key: language, value: column)
        in displayColumns.entries) {
      final translated = {
        for (final MapEntry(:key, :value) in displayCatalog.entries)
          if (value[column] != null) key,
      };
      final fallbacks = displayEnglishFallbacks[language]!;
      expect(translated.intersection(fallbacks), isEmpty, reason: language);
      expect({...translated, ...fallbacks}, catalogKeys, reason: language);
    }
  });
}
