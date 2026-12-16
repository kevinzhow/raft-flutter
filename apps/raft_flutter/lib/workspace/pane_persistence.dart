import 'dart:convert';

import 'workspace_panes.dart';

/// Same isolation tuple as WorkspaceDeviceStore: origin + principal + server.
/// The session owner binds these callbacks to its device cache; no global IO.
typedef PaneScope = ({String origin, String principal, String server});

abstract interface class PaneDeviceStorage {
  Future<String?> read(PaneScope scope);
  Future<void> write(PaneScope scope, String value);
}

/// Web tabsStore.ts:147-336. Only writes refresh anchor eviction order.
/// This persistence owner is bound to one immutable scope, preventing late
/// writes from being relabelled after switching account/server.
class PanePersistence {
  PanePersistence(this.storage, this.scope);
  final PaneDeviceStorage storage;
  final PaneScope scope;
  Future<void> _writes = Future.value();
  final _records = <String, dynamic>{};
  bool _restored = false;
  Future<WorkspacePanes> restore(ModuleRegistry registry) async {
    await _writes;
    final model = WorkspacePanes(registry);
    _records.clear();
    _restored = true;
    try {
      final raw = jsonDecode(await storage.read(scope) ?? '{}');
      if (raw is! Map || raw['v'] != 0 || raw['anchors'] is! Map) return model;
      final records = Map<String, dynamic>.from(raw['anchors'] as Map);
      final ordered = records.entries.toList()
        ..sort((a, b) => _at(b.value).compareTo(_at(a.value)));
      final ids = <String>{};
      for (final record in ordered.take(workspaceMaxAnchors)) {
        final value = record.value;
        if (value is! Map || value['panes'] is! List) continue;
        final e = model.entry(record.key);
        final keys = <String>{};
        for (final p in value['panes'] as List) {
          if (p is! Map ||
              !_validId(p['id']) ||
              p['tabs'] is! List ||
              !ids.add(p['id'] as String)) {
            continue;
          }
          final column = _validId(p['column'])
              ? p['column'] as String
              : p['id'] as String;
          if (!e.columns.containsKey(column) &&
              e.columns.length >= workspaceMaxColumns) {
            continue;
          }
          final pane = ShellPane(
            p['id'] as String,
            column,
            side: p['side'] == true,
          );
          for (final t in p['tabs'] as List) {
            if (t is! Map || !_validId(t['id']) || t['ref'] is! Map) continue;
            final fields = Map<String, Object?>.from(t['ref'] as Map);
            final kind = fields.remove('kind');
            if (kind is! String) continue;
            final ref = ObjectRef(kind, fields), id = t['id'] as String;
            final key = registry.key(ref, restoring: true);
            if (key == null || keys.contains(key) || ids.contains(id)) continue;
            ids.add(id);
            keys.add(key);
            model.tabs[id] = PaneTab(id, record.key, key, ref);
            pane.tabs.add(id);
          }
          if (pane.tabs.isEmpty) continue;
          pane.front = pane.tabs.contains(p['front'])
              ? p['front'] as String
              : pane.tabs.first;
          e.panes.add(pane);
        }
        // Web tabsStore.ts:246: panes stay grouped by column, in the order
        // their columns first appear.
        final byColumn = <String, List<ShellPane>>{};
        for (final pane in e.panes) {
          (byColumn[pane.column] ??= []).add(pane);
        }
        e.panes
          ..clear()
          ..addAll(byColumn.values.expand((column) => column));
        final sizes = value['sizes'];
        if (sizes is Map) {
          Map<String, double> pick(dynamic v) => v is Map
              ? {
                  for (final k in v.keys)
                    if (k is String &&
                        v[k] is num &&
                        (v[k] as num).isFinite &&
                        (v[k] as num) > 0)
                      k: (v[k] as num).toDouble(),
                }
              : {};
          model.resize(
            record.key,
            columns: pick(sizes['columns']),
            panes: pick(sizes['panes']),
          );
        }
        if (e.panes.isNotEmpty) {
          _records[record.key] = value;
        } else {
          model.anchors.remove(record.key);
        }
      }
    } catch (_) {
      _records.clear();
      return WorkspacePanes(registry);
    }
    return model;
  }

  static final _idPattern = RegExp(r'^[0-9A-Za-z_-]{1,128}$');
  static bool _validId(dynamic id) => id is String && _idPattern.hasMatch(id);
  static num _at(dynamic entry) =>
      entry is Map && entry['at'] is num ? entry['at'] as num : 0;
  Future<void> save(WorkspacePanes model, String anchor, {required int at}) {
    final e = model.anchors[anchor];
    final Map<String, Object?>? record;
    if (e == null || e.panes.isEmpty) {
      record = null;
    } else {
      record = {
        'at': at,
        'panes': [
          for (final p in e.panes)
            {
              'id': p.id,
              'column': p.column,
              'side': p.side,
              'front': p.front,
              'tabs': [
                for (final id in p.tabs)
                  {
                    'id': id,
                    'ref': {
                      for (final field in model.tabs[id]!.ref.toJson().entries)
                        if (![
                          'focusedMessageId',
                          'commentId',
                          'openComments',
                        ].contains(field.key))
                          field.key: field.value,
                    },
                  },
              ],
            },
        ],
        'sizes': {'columns': e.columnSizes, 'panes': e.paneSizes},
      };
    }
    final write = _writes.then((_) async {
      // Saved before restore: start from the stored anchors, so this write
      // does not drop them.
      if (!_restored) {
        _restored = true;
        try {
          final raw = jsonDecode(await storage.read(scope) ?? '{}');
          if (raw is Map && raw['v'] == 0 && raw['anchors'] is Map) {
            _records.addAll({
              ...Map<String, dynamic>.from(raw['anchors'] as Map),
              ..._records,
            });
          }
        } catch (_) {}
      }
      if (record == null) {
        _records.remove(anchor);
      } else {
        _records[anchor] = record;
      }
      final ordered = _records.entries.toList()
        ..sort((a, b) => _at(b.value).compareTo(_at(a.value)));
      _records
        ..clear()
        ..addEntries(ordered.take(workspaceMaxAnchors));
      await storage.write(scope, jsonEncode({'v': 0, 'anchors': _records}));
    });
    _writes = write.then<void>((_) {}, onError: (Object _) {});
    return write;
  }
}
