import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/src/l10n/display_catalogs.g.dart'
    show displayCatalog, displayColumns, displayKeyed;

String? _keyed(String language, (String, String) pair) =>
    displayKeyed[pair]?[displayColumns[language]!];

String? _text(String language, String source) =>
    displayCatalog[source]?[displayColumns[language]!];

/// A label whose English matches several Web keys falls back to English unless
/// the call site says which one it means. `raftTextZh` does that by naming the
/// Simplified Chinese of the intended key, which only separates keys that
/// differ there — `Saved` is three Web keys that are all 已保存 and yet three
/// different words in Russian. Those name the Web key itself.
void main() {
  test('every keyed label resolves per Web key, not per English', () {
    // Sidebar collection, a saved-state confirmation, and a filter: one
    // English word, three Russian words.
    expect(_keyed('ru', ('Saved', 'layout.sidebar.saved')), 'Сохранённое');
    expect(_keyed('ru', ('Saved', 'message.messageItem.saved')), 'Сохранено');
    expect(_keyed('ru', ('Saved', 'thread.filter.saved')), 'Сохранённые');

    // Settings nav labels, which reach their widget as data (labelKey).
    expect(_keyed('ru', ('Account', 'settings.tabs.account')), 'Аккаунт');
    expect(
      _keyed('ru', ('Feedback', 'settings.about.feedbackTitle')),
      'Обратная связь',
    );
    // Web v1.71.2 zh-tw.ts settings.tabs.account (was 帳號 in v1.45).
    expect(_keyed('zh-tw', ('Account', 'settings.tabs.account')), '帳戶');

    // Thirteen Web keys say "Dismiss": closing a failed migration notice is
    // the one Russian calls Скрыть (the other twelve are Закрыть), and the
    // one Spanish and Portuguese translate at all through this pair.
    const dismiss = ('Dismiss', 'agent.migration.dismissFailed');
    expect(_keyed('ru', dismiss), 'Скрыть');
    expect(_keyed('es', dismiss), 'Descartar');
    expect(_keyed('pt-br', dismiss), 'Dispensar');
  });

  test('every declared keyed label is generated for every language', () {
    for (final language in displayColumns.keys) {
      for (final (source, webKey) in raftKeyedLabels) {
        expect(
          _keyed(language, (source, webKey)),
          isNotNull,
          reason:
              '$language has no translation for $source ($webKey), so the '
              'label falls back to English where Web shows the language',
        );
      }
    }
  });

  test('the reply count is one ICU plural, so Russian gets few and many', () {
    const source = '{count, plural, one {# reply} other {# replies}}';
    final russian = _text('ru', source);
    expect(russian, isNotNull, reason: 'the count would stay English');
    // A two-way English branch cannot express these; the ICU message can.
    expect(russian, contains('few {'));
    expect(russian, contains('many {'));
    expect(_text('ja', source), isNotNull);
  });

  test('the composer placeholder uses the key Web actually renders', () {
    // Web `message.composer.messagePlaceholder`: the whole name, sigil
    // included, is the argument, so a language may put it first.
    expect(_text('ja', 'Message {channel}'), '{channel} へのメッセージ');
    expect(_text('ru', 'Message {channel}'), 'Отправить сообщение: {channel}');
  });
}
