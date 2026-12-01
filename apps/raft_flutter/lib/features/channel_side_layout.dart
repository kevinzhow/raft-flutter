import 'package:flutter/foundation.dart';

const channelSideCompactHeaderWidth = 240.0;

enum ChannelSideSection {
  thread,
  tasks,
  files,
  artifact,
  profile,
  context,
  details;

  static final _byName = ChannelSideSection.values.asNameMap();

  static ChannelSideSection? fromName(Object? name) =>
      name is String ? _byName[name] : null;
}

const channelSideMaxColumns = 4;

const channelSideMinSavedWidth = 160;
const channelSideMaxSavedWidth = 4000;

const channelSideSectionMinWidth = <ChannelSideSection, int>{
  ChannelSideSection.thread: 360,
  ChannelSideSection.tasks: 280,
  ChannelSideSection.files: 280,
  ChannelSideSection.artifact: 480,
  ChannelSideSection.profile: 320,
  ChannelSideSection.context: 320,
  ChannelSideSection.details: 320,
};

int channelSideColumnMinWidth(Iterable<ChannelSideSection> sections) {
  var widest = 0;
  for (final section in sections) {
    final min = channelSideSectionMinWidth[section]!;
    if (min > widest) widest = min;
  }
  return widest;
}

const _profileFollowers = [
  ChannelSideSection.context,
  ChannelSideSection.details,
];
bool _followsProfile(ChannelSideSection s) => _profileFollowers.contains(s);

int channelSideSectionWidth(ChannelSideSection section) {
  for (final column in ChannelSideLayout.defaults.columns) {
    if (column.sections.contains(section)) return column.width;
  }
  return 360;
}

@immutable
class ChannelSideColumn {
  const ChannelSideColumn(this.sections, this.width);
  final List<ChannelSideSection> sections;

  final int width;

  @override
  bool operator ==(Object other) =>
      other is ChannelSideColumn &&
      other.width == width &&
      listEquals(other.sections, sections);

  @override
  int get hashCode => Object.hash(width, Object.hashAll(sections));

  @override
  String toString() => '${sections.map((s) => s.name).join('+')}@$width';
}

class VisibleChannelSideColumn {
  const VisibleChannelSideColumn({
    required this.column,
    required this.sections,
    required this.width,
    required this.minWidth,
  });

  final int column;

  final List<ChannelSideSection> sections;
  final int width;
  final int minWidth;
}

sealed class ChannelSideDrop {
  const ChannelSideDrop();
}

class ChannelSideDropInto extends ChannelSideDrop {
  const ChannelSideDropInto(this.column, this.before);
  final int column;
  final ChannelSideSection? before;
}

class ChannelSideDropNewColumn extends ChannelSideDrop {
  const ChannelSideDropNewColumn(this.at);
  final int at;
}

@immutable
class ChannelSideLayout {
  const ChannelSideLayout(this.columns);
  final List<ChannelSideColumn> columns;

  static const defaults = ChannelSideLayout([
    ChannelSideColumn([ChannelSideSection.thread], 400),
    ChannelSideColumn([
      ChannelSideSection.tasks,
      ChannelSideSection.files,
    ], 360),
    ChannelSideColumn([ChannelSideSection.artifact], 480),
    ChannelSideColumn([
      ChannelSideSection.profile,
      ChannelSideSection.context,
      ChannelSideSection.details,
    ], 400),
  ]);

  static bool _isThreadAlone(ChannelSideColumn column) =>
      column.sections.length == 1 &&
      column.sections.single == ChannelSideSection.thread;

  static int _sideCount(List<ChannelSideColumn> columns) =>
      columns.where((column) => !_isThreadAlone(column)).length;

  static ChannelSideLayout? parse(Object? raw) {
    if (raw is! Map) return null;
    final v = raw['v'], columns = raw['columns'];
    if (v is! num || v != 1) return null;
    if (columns is! List ||
        columns.isEmpty ||
        columns.length > channelSideMaxColumns + 1) {
      return null;
    }
    final seen = <ChannelSideSection>{};
    final parsed = <ChannelSideColumn>[];
    for (final column in columns) {
      if (column is! Map) return null;
      final sections = column['sections'], width = column['width'];
      if (sections is! List || sections.isEmpty) return null;
      if (width is! num ||
          !width.isFinite ||
          width != width.truncateToDouble() ||
          width < channelSideMinSavedWidth ||
          width > channelSideMaxSavedWidth) {
        return null;
      }
      final own = <ChannelSideSection>[];
      for (final name in sections) {
        final section = ChannelSideSection.fromName(name);
        if (section == null) continue;
        if (!seen.add(section)) return null;
        own.add(section);
      }
      if (own.isNotEmpty) parsed.add(ChannelSideColumn(own, width.toInt()));
    }
    if (parsed.isEmpty || _sideCount(parsed) > channelSideMaxColumns) {
      return null;
    }
    return ChannelSideLayout(parsed);
  }

  ChannelSideLayout complete() {
    final columns = [
      for (final column in this.columns)
        ChannelSideColumn([...column.sections], column.width),
    ];
    final placed = {for (final column in columns) ...column.sections};
    for (final section in ChannelSideSection.values) {
      if (placed.contains(section)) continue;
      ChannelSideColumn? profileColumn;
      if (_followsProfile(section)) {
        for (final column in columns) {
          if (column.sections.contains(ChannelSideSection.profile)) {
            profileColumn = column;
            break;
          }
        }
      }
      if (section == ChannelSideSection.thread) {
        columns.insert(
          0,
          ChannelSideColumn([
            ChannelSideSection.thread,
          ], defaults.columns[0].width),
        );
      } else if (profileColumn != null) {
        profileColumn.sections.add(section);
      } else if (section == ChannelSideSection.artifact ||
          section == ChannelSideSection.profile ||
          _followsProfile(section)) {
        if (_sideCount(columns) < channelSideMaxColumns) {
          columns.add(
            ChannelSideColumn([section], channelSideSectionWidth(section)),
          );
        } else {
          columns.last.sections.add(section);
        }
      } else {
        ChannelSideColumn? sibling;
        for (final column in columns) {
          if (column.sections.any(
            (s) =>
                s == ChannelSideSection.tasks || s == ChannelSideSection.files,
          )) {
            sibling = column;
          }
        }
        if (sibling != null) {
          sibling.sections.add(section);
        } else if (_sideCount(columns) < channelSideMaxColumns) {
          columns.add(ChannelSideColumn([section], defaults.columns[1].width));
        } else {
          columns.last.sections.add(section);
        }
      }
      placed.add(section);
    }
    return _foldFollowerOnlyColumns(columns);
  }

  List<VisibleChannelSideColumn> visible(Set<ChannelSideSection> open) {
    final result = <VisibleChannelSideColumn>[];
    for (var index = 0; index < columns.length; index++) {
      final column = columns[index];
      final sections = column.sections.where(open.contains).toList();
      if (sections.isEmpty) continue;
      result.add(
        VisibleChannelSideColumn(
          column: index,
          sections: sections,
          width: column.width,
          minWidth: channelSideColumnMinWidth(sections),
        ),
      );
    }
    return result;
  }

  ChannelSideLayout move(ChannelSideSection section, ChannelSideDrop drop) {
    final from = columns.indexWhere((c) => c.sections.contains(section));
    if (from < 0) return this;
    final moving = _movingSections(columns[from].sections, section);
    ChannelSideColumn without(ChannelSideColumn column) => ChannelSideColumn(
      column.sections.where((s) => !moving.contains(s)).toList(),
      column.width,
    );
    switch (drop) {
      case ChannelSideDropInto(:final column, :final before):
        if (column < 0 ||
            column >= columns.length ||
            (before != null && moving.contains(before))) {
          return this;
        }
        if (before != null && !columns[column].sections.contains(before)) {
          return this;
        }
        final next = columns.map(without).toList();
        final into = next[column].sections;
        into.insertAll(
          before == null ? into.length : into.indexOf(before),
          moving,
        );
        final folded = _foldFollowerOnlyColumns(
          next.where((c) => c.sections.isNotEmpty).toList(),
        );
        return folded.same(this) ? this : folded;
      case ChannelSideDropNewColumn(:final at):
        if (at < 0 || at > columns.length) return this;
        final alone = columns[from].sections.every(moving.contains);
        if (alone && (at == from || at == from + 1)) return this;
        final width = alone
            ? columns[from].width
            : channelSideSectionWidth(section);
        final next = columns.map(without).toList()
          ..insert(at, ChannelSideColumn([...moving], width));
        final folded = _foldFollowerOnlyColumns(
          next.where((c) => c.sections.isNotEmpty).toList(),
        );
        if (folded.same(this)) return this;
        return _sideCount(folded.columns) > channelSideMaxColumns
            ? this
            : folded;
    }
  }

  static List<ChannelSideSection> _movingSections(
    List<ChannelSideSection> sections,
    ChannelSideSection section,
  ) {
    if (section != ChannelSideSection.profile) return [section];
    final moving = [ChannelSideSection.profile];
    for (
      var at = sections.indexOf(ChannelSideSection.profile) + 1;
      at < sections.length && _followsProfile(sections[at]);
      at++
    ) {
      moving.add(sections[at]);
    }
    return moving;
  }

  static ChannelSideLayout _foldFollowerOnlyColumns(
    List<ChannelSideColumn> columns,
  ) {
    final unchanged = ChannelSideLayout(columns);
    final withProfile = columns.indexWhere(
      (c) => c.sections.contains(ChannelSideSection.profile),
    );
    final lone = columns
        .where((c) => c.sections.every(_followsProfile))
        .toList();
    if (lone.isEmpty || withProfile < 0) return unchanged;
    final kept = [
      for (final column in columns)
        if (!lone.contains(column))
          ChannelSideColumn([...column.sections], column.width),
    ];
    final profile = kept
        .firstWhere((c) => c.sections.contains(ChannelSideSection.profile))
        .sections;
    final start = profile.indexOf(ChannelSideSection.profile) + 1;
    var end = start;
    while (end < profile.length && _followsProfile(profile[end])) {
      end++;
    }
    final run =
        [
          ...profile.sublist(start, end),
          for (final column in lone) ...column.sections,
        ]..sort(
          (x, y) => _profileFollowers.indexOf(x) - _profileFollowers.indexOf(y),
        );
    profile.replaceRange(start, end, run);
    return ChannelSideLayout(kept);
  }

  ChannelSideLayout resize(int column, num width) {
    if (column < 0 || column >= columns.length || width.isNaN) return this;
    final clamped = width
        .clamp(channelSideMinSavedWidth, channelSideMaxSavedWidth)
        .round();
    if (columns[column].width == clamped) return this;
    return ChannelSideLayout([
      for (var i = 0; i < columns.length; i++)
        i == column
            ? ChannelSideColumn([...columns[i].sections], clamped)
            : columns[i],
    ]);
  }

  Map<String, Object?> toJson() => {
    'v': 1,
    'columns': [
      for (final column in columns)
        {
          'sections': [for (final s in column.sections) s.name],
          'width': column.width,
        },
    ],
  };

  bool same(ChannelSideLayout other) => listEquals(columns, other.columns);

  @override
  bool operator ==(Object other) => other is ChannelSideLayout && same(other);

  @override
  int get hashCode => Object.hashAll(columns);

  @override
  String toString() => columns.join(' | ');
}
