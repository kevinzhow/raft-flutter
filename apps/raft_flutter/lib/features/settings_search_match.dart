import 'package:unorm_dart/unorm_dart.dart' as unorm;

class SettingsSearchEntry {
  const SettingsSearchEntry({
    required this.id,
    required this.page,
    required this.name,
    required this.aliases,
    this.description,
    this.section,
    this.aliasesZh = const [],
  });

  final String id;

  final String page;
  final String name;
  final String? description, section;
  final List<String> aliases, aliasesZh;
}

class SearchableSetting {
  const SearchableSetting({
    required this.id,
    required this.page,
    required this.name,
    required this.pageLabel,
    this.description,
    this.sectionLabel,
    this.aliases = const [],
  });

  final String id;

  final String page;
  final String name, pageLabel;
  final String? description;

  final String? sectionLabel;

  final List<String> aliases;
}

enum SettingsSearchMatchField { name, alias, description, where }

class SettingsSearchResult {
  const SettingsSearchResult(this.setting, this.field, [this.alias]);
  final SearchableSetting setting;
  final SettingsSearchMatchField field;

  final String? alias;
}

String normalizeSettingsSearchText(String text) =>
    unorm.nfkc(text).toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

SettingsSearchResult? _match(SearchableSetting setting, String query) {
  bool has(String? text) =>
      text != null && normalizeSettingsSearchText(text).contains(query);
  if (has(setting.name)) {
    return SettingsSearchResult(setting, SettingsSearchMatchField.name);
  }
  final alias = setting.aliases.where(has).firstOrNull;
  if (alias != null) {
    return SettingsSearchResult(setting, SettingsSearchMatchField.alias, alias);
  }
  if (has(setting.description)) {
    return SettingsSearchResult(setting, SettingsSearchMatchField.description);
  }
  final where = setting.sectionLabel == null
      ? setting.pageLabel
      : '${setting.pageLabel} ${setting.sectionLabel}';
  if (has(where)) {
    return SettingsSearchResult(setting, SettingsSearchMatchField.where);
  }
  return null;
}

List<SettingsSearchResult> searchSettings(
  List<SearchableSetting> settings,
  String query,
) {
  final normalized = normalizeSettingsSearchText(query);
  if (normalized.isEmpty) return const [];
  final found = <(SettingsSearchResult, int)>[];
  for (var i = 0; i < settings.length; i++) {
    final result = _match(settings[i], normalized);
    if (result != null) found.add((result, i));
  }
  found.sort((a, b) {
    final byField = a.$1.field.index.compareTo(b.$1.field.index);
    return byField != 0 ? byField : a.$2.compareTo(b.$2);
  });
  return [for (final (result, _) in found) result];
}

List<String> settingsSearchAliases(
  SettingsSearchEntry entry, {
  required bool zh,
}) => {...(zh ? entry.aliasesZh : const <String>[]), ...entry.aliases}.toList();
