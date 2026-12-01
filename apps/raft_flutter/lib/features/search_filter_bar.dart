import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import 'resource_filters.dart';
import 'task_selection_filter.dart';

class SearchFilterBar extends StatelessWidget {
  const SearchFilterBar({
    super.key,
    required this.filters,
    required this.senders,
    required this.conversations,
    required this.menus,
    required this.queryIsEmpty,
    required this.scope,
    required this.valid,
    required this.onChanged,
    this.channelLabel,
    this.channelOptions,
    this.channelGlyph,
    this.scopeConversation,
  });

  final ResourceFilters filters;
  final List<ResourceSender> senders;

  final Map<String, String> conversations;
  final List<RaftComboboxItem>? channelOptions;

  final Set<MenuController> menus;

  final bool queryIsEmpty;

  final String scope;
  final bool Function() valid;
  final VoidCallback onChanged;

  final String Function(String id)? channelLabel;
  final RaftGlyph Function(String id)? channelGlyph;
  final String? scopeConversation;

  static const timeRanges = {
    'any': 'Any time',
    'today': 'Today',
    '7d': 'Last 7 days',
    '30d': 'Last 30 days',
  };
  static const sorts = {'relevance': 'Relevant', 'recent': 'Recent'};

  static String choiceLabel(BuildContext context, String source) =>
      source == 'Recent'
      ? raftTextZh(context, source, '最新')
      : raftText(context, source);

  @override
  Widget build(BuildContext context) {
    final senderOptions = {
      for (final sender in senders)
        sender.key:
            '${sender.label} · ${raftText(context, sender.type == 'user' ? 'Human' : 'Agent')}',
    };
    Widget picker(
      String field,
      String tooltip,
      Map<String, String> options,
      Set<String> selected,
      void Function(String) toggle,
      VoidCallback clear, {
      String? label,
      RaftGlyph? glyph,
      bool single = false,
    }) => TaskSelectionFilter(
      key: ValueKey('$scope:$field'),
      field: field,
      tooltip: tooltip,
      label: label,
      glyph: glyph,
      options: options,
      selection: selected,
      valid: valid,
      closeOnSelect: single,
      searchFilter: true,
      combobox: field == 'Channel',
      comboboxItems: field == 'Channel' ? channelOptions : null,
      onToggle: (key) {
        if (!valid()) return;
        toggle(key);
        onChanged();
      },
      onClear: () {
        if (!valid()) return;
        clear();
        onChanged();
      },
      beforeOpen: (menu) {
        for (final other in menus) {
          if (!identical(menu, other) && other.isOpen) other.close();
        }
      },
      onController: (menu, add) {
        add ? menus.add(menu) : menus.remove(menu);
      },
    );
    Widget dropdown(
      String title,
      String label,
      Map<String, String> choices,
      void Function(String) changed,
    ) {
      final sort = title == 'Sort Search Results';
      final localized = choiceLabel(context, label);
      return RaftDropdownMenu(
        key: ValueKey('$scope:$title'),
        label: localized,
        align: sort ? RaftDropdownAlign.end : RaftDropdownAlign.start,
        enabled: !sort || !queryIsEmpty,
        snapShadowToDevicePixels: true,
        triggerBuilder: (_, focusNode, press) => RaftPickerTriggerButton(
          label: localized,
          focusNode: focusNode,
          glyph: sort ? RaftGlyph.arrowDownUp : RaftGlyph.calendarRange,
          fitToolbar: true,
          snapToDevicePixels: true,
          selected: sort
              ? filters.searchSort != 'relevance'
              : filters.timeRange != 'any',
          onPressed: press,
        ),
        entries: [
          for (final entry in choices.entries)
            RaftMenuEntry(
              label: choiceLabel(context, entry.value),
              onPressed: () {
                if (valid()) {
                  changed(entry.key);
                  onChanged();
                }
              },
            ),
        ],
      );
    }

    final scrolling = <Widget>[
      picker(
        'From',
        'Filter by Sender',
        senderOptions,
        {if (filters.sender != null) filters.sender!.key},
        (key) => filters.selectSender(
          senders.where((s) => s.key == key).firstOrNull,
        ),
        () => filters.selectSender(null),
        single: true,
        label: filters.sender == null
            ? raftText(context, 'From')
            : '${raftText(context, 'From')}: ${filters.sender!.label}',
        glyph: RaftGlyph.userCircle2,
      ),
      picker(
        'Scope',
        'Search Scope',
        const {
          'mentioned': 'Mentions Me',
          'humans': 'Humans',
          'agents': 'Agents',
        },
        filters.scopes,
        filters.toggleScope,
        filters.scopes.clear,
        glyph: RaftGlyph.atSign,
      ),
      if (scopeConversation case final conversation?)
        RaftBadge(
          label: raftFormat(context, 'In {conversation}', {
            'conversation': conversation,
          }),
          appearance: RaftBadgeRecipeAppearance.soft,
          variant: RaftBadgeRecipeVariant.information,
        )
      else if (filters.channelId != null && channelLabel != null)
        RaftTextButton(
          key: ValueKey('$scope:Channel'),
          label: channelLabel!(filters.channelId!),
          glyph: channelGlyph?.call(filters.channelId!) ?? RaftGlyph.hash,
          trailingGlyph: RaftGlyph.x,
          variant: RaftControlVariant.primary,
          selected: true,
          visualHeight: RaftMetrics.buttonSm,
          onPressed: () {
            if (valid()) {
              filters.channelId = null;
              onChanged();
            }
          },
        )
      else
        picker(
          'Channel',
          'Filter by Channel',
          conversations,
          {if (filters.channelId != null) filters.channelId!},
          (id) => filters.channelId = id,
          () => filters.channelId = null,
          single: true,
          glyph: RaftGlyph.hash,
        ),
      dropdown(
        'Search Date Range',
        // ignore: raft_lints/avoid_render_index_assertion -- timeRange is validated when restored (search_memory.dart) and only set from this dropdown.
        timeRanges[filters.timeRange]!,
        timeRanges,
        (value) => filters.timeRange = value,
      ),
    ];
    final sort = dropdown(
      'Sort Search Results',
      filters.searchSort == 'recent' ? 'Recent' : 'Relevant',
      sorts,
      (value) => filters.searchSort = value,
    );
    final active = [
      filters.sender != null,
      filters.scopes.isNotEmpty,
      scopeConversation == null && filters.channelId != null,
      filters.timeRange != 'any',
    ];
    final clearAll = RaftButton(
      label: 'Clear all',
      uiVariant: RaftButtonVariant.ghost,
      uiSize: RaftButtonSize.md,
      snapBorderToDevicePixels: true,
      onPressed: () {
        if (valid()) {
          final fixedChannel = scopeConversation == null
              ? null
              : filters.channelId;
          filters.clearSearchFilters();
          filters.channelId = fixedChannel;
          onChanged();
        }
      },
    );
    return RaftFitToolbar(
      semanticLabel: raftText(context, 'Search filters'),
      children: [
        RaftFitGroup(
          firstLine: true,
          scroll: true,
          showScrollbar: true,
          end:
              (scopeConversation == null
                  ? filters.hasSearchFilter
                  : filters.sender != null ||
                        filters.scopes.isNotEmpty ||
                        filters.timeRange != 'any')
              ? clearAll
              : null,
          items: [
            for (final (index, chip) in scrolling.indexed)
              RaftFitChild(active: active[index], child: chip),
          ],
        ),
        RaftFitGroup(firstLine: true, items: [RaftFitChild(child: sort)]),
      ],
    );
  }
}
