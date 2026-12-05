// Web 1.45 useOpenAppDetail.ts and appDetailHost.ts: the one App whose
// details are open on the Apps page, and where they stand. The page owns the
// open App ([AppDetailSlot]); its details are a column beside the list or a
// layer over it ([AppDetailFrame]). Without a page (Settings › Applications)
// they open as a centred dialog.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import 'yours_apps.dart';

/// Which details: an installed App, a Raft App's listing, a connected
/// service's listing, or a connected service this Server has.
enum AppDetailKind { installed, listing, serviceListing, mcp }

/// The open App as its card names it, so the card shows selected.
@immutable
class OpenAppDetail {
  const OpenAppDetail(this.kind, this.appKey);
  final AppDetailKind kind;
  final String appKey;

  @override
  bool operator ==(Object other) =>
      other is OpenAppDetail && other.kind == kind && other.appKey == appKey;

  @override
  int get hashCode => Object.hash(kind, appKey);
}

/// Builds the open App's details; [close] closes them.
typedef AppDetailBuilder = Widget Function(
  BuildContext context,
  VoidCallback close,
);

class _Shown {
  _Shown(this.detail, this.builder);
  final OpenAppDetail detail;
  final AppDetailBuilder builder;
  final done = Completer<void>();
}

/// The page's open App, one at a time: opening another replaces it.
class AppDetailSlot extends ChangeNotifier {
  _Shown? _shown;

  OpenAppDetail? get open => _shown?.detail;

  bool isOpen(AppDetailKind kind, String appKey) =>
      open == OpenAppDetail(kind, appKey);

  /// Whether a Yours card's details are open: the card shows selected.
  bool showsYours(YoursApp entry) => switch (entry) {
    YoursInstalledApp(:final app) => isOpen(AppDetailKind.installed, app.id),
    YoursServiceApp(:final app) => isOpen(AppDetailKind.mcp, '${app['id']}'),
    YoursBuiltApp() => false,
  };

  /// Whether a Discover row's details are open: a Raft App's listing, or a
  /// connected service's.
  bool showsListingRow(Map<String, dynamic> row) => switch (row['app']) {
    final Map<String, dynamic> app when row['kind'] == 'app' => isOpen(
      AppDetailKind.listing,
      '${app['id']}',
    ),
    _ => isOpen(AppDetailKind.serviceListing, '${row['id']}'),
  };

  /// Shows [detail]; completes once it closes or another replaces it.
  Future<void> show(OpenAppDetail detail, AppDetailBuilder builder) {
    final previous = _shown;
    final shown = _shown = _Shown(detail, builder);
    previous?.done.complete();
    notifyListeners();
    return shown.done.future;
  }

  void _close(_Shown shown) {
    if (identical(_shown, shown)) {
      _shown = null;
      notifyListeners();
    }
    if (!shown.done.isCompleted) shown.done.complete();
  }

  void close() {
    if (_shown case final shown?) _close(shown);
  }

  Widget? _build(BuildContext context) => switch (_shown) {
    null => null,
    // Back closes them before the page, as Web's history entry does.
    final shown => RaftBackDismiss(
      key: ObjectKey(shown),
      onDismiss: () => _close(shown),
      child: shown.builder(context, () => _close(shown)),
    ),
  };

  @override
  void dispose() {
    if (_shown case final shown? when !shown.done.isCompleted) {
      shown.done.complete();
    }
    super.dispose();
  }
}

/// Opens [detail] in the page's [slot], or, with none, as a centred dialog.
Future<void> presentAppDetail(
  BuildContext context,
  AppDetailSlot? slot,
  OpenAppDetail detail,
  AppDetailBuilder builder,
) =>
    slot?.show(detail, builder) ??
    showRaftDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (modal) => builder(modal, () => Navigator.of(modal).pop()),
    );

/// The Apps page: its [list] (head included), and the open App's details
/// beside it or over it, by the window's and the page's widths. The page
/// listens to [slot] and rebuilds this with its cards.
class AppDetailFrame extends StatelessWidget {
  const AppDetailFrame({super.key, required this.slot, required this.list});

  final AppDetailSlot slot;
  final Widget list;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) => RaftAppDetailLayout(
      list: list,
      placement: raftAppDetailPlacement(
        hosted: true,
        window: MediaQuery.sizeOf(context).width,
        region: size.maxWidth,
      ),
      detail: slot._build(context),
    ),
  );
}
