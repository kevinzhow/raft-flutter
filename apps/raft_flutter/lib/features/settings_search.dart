import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:unorm_dart/unorm_dart.dart' as unorm;

import 'resource_search.dart' show SearchHighlight;
import 'settings_search_index.dart';
import 'settings_search_match.dart';

class SettingsSearchHost {
  const SettingsSearchHost({
    required this.open,
    required this.searchEverywhere,
    this.shown = _everything,
    this.serverName = '',
    this.desktopApp = false,
  });

  static bool _everything(String id) => true;

  final void Function(String page, String id, {required bool fromKeyboard})
  open;

  final void Function(String query) searchEverywhere;

  final bool Function(String id) shown;

  final String serverName;

  final bool desktopApp;
}

class SettingsSearchPage {
  const SettingsSearchPage(this.id, this.label);
  final String id, label;
}

const _serverPageTitle = {
  'theme': 'Theme on {serverName}',
  'server-notifications': 'Notifications on {serverName}',
};

List<SearchableSetting> searchableSettings(
  BuildContext context,
  SettingsSearchHost host,
  List<SettingsSearchPage> pages,
) {
  final zh = Localizations.maybeLocaleOf(context)?.languageCode == 'zh';
  final order = {for (var i = 0; i < pages.length; i++) pages[i].id: i};
  final labels = {for (final page in pages) page.id: page.label};
  final values = {'serverName': host.serverName};
  String text(String source) => raftFormat(context, source, values);
  final settings = <SearchableSetting>[];
  for (final entry in settingsSearchIndex) {
    if (!order.containsKey(entry.page) || !host.shown(entry.id)) continue;
    final desktopCard = host.desktopApp && entry.id == 'push-notifications';
    final serverPage = _serverPageTitle[entry.page];
    settings.add(
      SearchableSetting(
        id: entry.id,
        page: entry.page,
        name: text(desktopCard ? 'Desktop notifications' : entry.name),
        description: desktopCard || entry.description == null
            ? null
            : text(entry.description!),
        pageLabel: text(serverPage ?? labels[entry.page]!),
        sectionLabel: entry.section == null ? null : text(entry.section!),
        aliases: settingsSearchAliases(entry, zh: zh),
      ),
    );
  }
  final indexed = [for (var i = 0; i < settings.length; i++) (settings[i], i)]
    ..sort((a, b) {
      final byPage = order[a.$1.page]!.compareTo(order[b.$1.page]!);
      return byPage != 0 ? byPage : a.$2.compareTo(b.$2);
    });
  return [for (final (setting, _) in indexed) setting];
}

bool settingsSearching(String query) =>
    normalizeSettingsSearchText(query).isNotEmpty;

class SettingsSearchField extends StatelessWidget {
  const SettingsSearchField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onEnter,
    required this.onDown,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  final VoidCallback onEnter;

  final bool Function() onDown;

  static const fieldKey = Key('settings-search-input');

  static const clearKey = Key('settings-search-clear');

  void _clear() {
    controller.clear();
    onChanged('');
    focusNode.requestFocus();
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || controller.value.composing.isValid) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      return onDown() ? KeyEventResult.handled : KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape &&
        controller.text.isEmpty) {
      focusNode.unfocus();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = raftText(context, 'Search settings');
    return RaftSettingsSearchFrame(
      key: const Key('settings-search'),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _key,
        child: Semantics(
          container: true,
          label: placeholder,
          child: RaftInputGroup(
            leading: const RaftInputGroupAddon.icon(RaftGlyph.search),
            controller: controller,
            focusNode: focusNode,
            fieldKey: fieldKey,
            clearKey: clearKey,
            hintText: placeholder,
            semanticLabel: placeholder,
            onChanged: onChanged,
            onSubmitted: (_) => onEnter(),
            clearLabel: raftText(context, 'Clear search'),
            onClear: _clear,
            clearOnEscape: true,
          ),
        ),
      ),
    );
  }
}

class SettingsSearchResults extends StatefulWidget {
  const SettingsSearchResults({
    super.key,
    required this.results,
    required this.query,
    required this.field,
    required this.isOpen,
    required this.onOpen,
    required this.onSearchEverywhere,
  });
  final List<SettingsSearchResult> results;
  final String query;

  final FocusNode field;

  final bool Function(SearchableSetting setting) isOpen;
  final void Function(SearchableSetting setting, {required bool fromKeyboard})
  onOpen;
  final VoidCallback onSearchEverywhere;

  static const listKey = Key('settings-search-results');
  static const emptyKey = Key('settings-search-empty');
  static const everywhereKey = Key('settings-search-everywhere');
  static Key rowKey(String id) => Key('settings-search-result-$id');

  @override
  State<SettingsSearchResults> createState() => SettingsSearchResultsState();
}

class SettingsSearchResultsState extends State<SettingsSearchResults> {
  final _nodes = <String, FocusNode>{};

  FocusNode _node(String id) => _nodes.putIfAbsent(
    id,
    () => FocusNode(debugLabel: 'settings-search-$id'),
  );

  bool focusFirst() {
    final first = widget.results.firstOrNull;
    if (first == null) return false;
    _node(first.setting.id).requestFocus();
    return true;
  }

  @override
  void didUpdateWidget(SettingsSearchResults oldWidget) {
    super.didUpdateWidget(oldWidget);
    final live = {for (final r in widget.results) r.setting.id};
    for (final id in [..._nodes.keys]) {
      if (!live.contains(id)) _nodes.remove(id)?.dispose();
    }
  }

  @override
  void dispose() {
    for (final node in _nodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (event is KeyUpEvent ||
        (key != LogicalKeyboardKey.arrowDown &&
            key != LogicalKeyboardKey.arrowUp &&
            key != LogicalKeyboardKey.escape)) {
      return KeyEventResult.ignored;
    }
    final ids = [for (final r in widget.results) r.setting.id];
    final at = ids.indexWhere((id) => _nodes[id]?.hasFocus ?? false);
    if (at < 0) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.escape) {
      widget.field.requestFocus();
    } else if (key == LogicalKeyboardKey.arrowDown) {
      if (at + 1 < ids.length) _node(ids[at + 1]).requestFocus();
    } else if (at == 0) {
      widget.field.requestFocus();
    } else {
      _node(ids[at - 1]).requestFocus();
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.results.isEmpty) {
      return RaftEmptyState(
        key: SettingsSearchResults.emptyKey,
        glyph: RaftGlyph.search,
        title: raftFormat(context, 'No settings match "{query}"', {
          'query': widget.query.trim(),
        }),
        detail: raftText(
          context,
          'Try another word, or search everything for messages and people.',
        ),
        action: RaftButton(
          key: SettingsSearchResults.everywhereKey,
          label: raftText(context, 'Search everywhere'),
          uiVariant: RaftButtonVariant.outline,
          onPressed: widget.onSearchEverywhere,
        ),
      );
    }
    final markQuery = unorm.nfkc(widget.query);
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _key,
      child: Semantics(
        container: true,
        label: raftText(context, 'Search settings'),
        child: RaftSettingsSearchResultList(
          listKey: SettingsSearchResults.listKey,
          children: [
            for (final result in widget.results)
              _row(context, result, markQuery),
          ],
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    SettingsSearchResult result,
    String markQuery,
  ) {
    final setting = result.setting;
    final where = setting.sectionLabel == null
        ? setting.pageLabel
        : '${setting.pageLabel} · ${setting.sectionLabel}';
    final subtitle = result.alias == null ? where : '$where · ${result.alias}';
    return RaftSettingsSearchResultRow(
      key: SettingsSearchResults.rowKey(setting.id),
      focusNode: _node(setting.id),
      selected: widget.isOpen(setting),
      semanticLabel: '${setting.name}, $subtitle',
      onOpen: (fromKeyboard) =>
          widget.onOpen(setting, fromKeyboard: fromKeyboard),
      title: (context, style) =>
          SearchHighlight(text: setting.name, query: markQuery, style: style),
      subtitle: (context, style) =>
          SearchHighlight(text: subtitle, query: markQuery, style: style),
    );
  }
}
