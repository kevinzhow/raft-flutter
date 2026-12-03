import 'dart:collection';

/// A generated combination table whose columns omit axes that cannot change
/// the class list for that slot.
final class RaftRecipeCombinationTable extends ListBase<List<int>> {
  const RaftRecipeCombinationTable(this.length, this._columns);

  @override
  final int length;
  final List<RaftRecipeCombinationColumn> _columns;

  @override
  set length(int value) => throw UnsupportedError('Immutable recipe table');

  @override
  List<int> operator [](int index) {
    RangeError.checkValidIndex(index, this, 'index', length);
    return _RaftRecipeCombinationRow(index, _columns);
  }

  @override
  void operator []=(int index, List<int> value) =>
      throw UnsupportedError('Immutable recipe table');
}

/// One slot's class-list indices, ordered by its contributing recipe axes.
final class RaftRecipeCombinationColumn {
  const RaftRecipeCombinationColumn(this._axes, this._classLists);

  final List<({int stride, int options})> _axes;
  final List<int> _classLists;

  int _classListAt(int combination) {
    var index = 0;
    for (final axis in _axes) {
      final option = combination ~/ axis.stride % axis.options;
      index = index * axis.options + option;
    }
    return _classLists[index];
  }
}

final class _RaftRecipeCombinationRow extends ListBase<int> {
  _RaftRecipeCombinationRow(this._combination, this._columns);

  final int _combination;
  final List<RaftRecipeCombinationColumn> _columns;

  @override
  int get length => _columns.length;

  @override
  set length(int value) => throw UnsupportedError('Immutable recipe row');

  @override
  int operator [](int index) => _columns[index]._classListAt(_combination);

  @override
  void operator []=(int index, int value) =>
      throw UnsupportedError('Immutable recipe row');
}
