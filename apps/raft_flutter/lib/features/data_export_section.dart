// Settings › Data & privacy › the exports (Web v1.45.0
// features/settings/dataExport/dataExportHooks.ts, DataExportRow.tsx): the
// mount's list, read again every 5 s while an export is being prepared and
// the page is in view; Export while nothing is in flight and the wait is
// over; each export's row, with Download for each part and Delete.
import 'dart:async';
import 'dart:io' show Directory;

import 'package:dio/dio.dart' show Dio;
import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/cause_notice.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import '../platform/attachment_files.dart';
import 'administration_support.dart' show adminConfirm;
import 'agent_detail_view.dart' show agentTimeFormatter;
import 'data_export_link.dart';
import 'data_export_presentation.dart';
import 'data_export_request_dialog.dart';

/// While an export is being prepared, the list is read again this often
/// (Web `DATA_EXPORT_POLL_MS`).
const _pollEvery = Duration(seconds: 5);

/// The list as the section shows it, with the way to read it again.
class DataExportView {
  const DataExportView({required this.list, required this.reload});
  final DataExportList list;
  final Future<void> Function() reload;
}

/// Reads [mount]'s list and hands it to [builder]: null while data export is
/// off here (the 404 every one of its routes answers then, or `available`
/// false for someone who may not ask), so the section shows what it shows
/// without data export (Web `useDataExportList`).
class DataExportLoad extends StatefulWidget {
  const DataExportLoad({
    super.key,
    required this.controller,
    required this.mount,
    required this.builder,
  });

  final WorkspaceController controller;
  final DataExportMount mount;
  final Widget Function(BuildContext context, DataExportView? view) builder;

  @override
  State<DataExportLoad> createState() => _DataExportLoadState();
}

class _DataExportLoadState extends State<DataExportLoad> {
  WorkspaceController get w => widget.controller;
  DataExportList? list;
  RaftForegroundPeriodic? poll;
  int _ticket = 0;

  /// The first read has answered: a null [list] then means data export is
  /// off here, not that it is still being read.
  bool _settled = false;

  /// Whose list [list] is, or is being read for: the controller, the mount,
  /// and the account or server it belongs to ([dataExportFence]).
  String? _readFor;
  String get _identity =>
      '${identityHashCode(w)}|${widget.mount.base}|${dataExportFence(w, widget.mount)}';

  @override
  void initState() {
    super.initState();
    unawaited(reload());
    w.foregroundChanges.addListener(resumed);
  }

  @override
  void didUpdateWidget(DataExportLoad old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.foregroundChanges.removeListener(resumed);
      w.foregroundChanges.addListener(resumed);
    }
    // Another account signed in, or another mount: the list shown is not
    // this one's, and a read in flight for it is dropped when it lands.
    if (_identity != _readFor) {
      list = null;
      _settled = false;
      unawaited(reload());
    }
    syncPoll();
  }

  /// Back in view with an export being prepared: read it now, so the row is
  /// current as soon as the person looks (Web reloads on `visibilitychange`).
  void resumed() {
    if (w.foregroundChanges.value && (list?.preparing ?? false)) {
      unawaited(reload());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    syncPoll();
  }

  @override
  void dispose() {
    w.foregroundChanges.removeListener(resumed);
    poll?.dispose();
    super.dispose();
  }

  /// The re-read runs only while an export is being prepared and this page is
  /// in view: a hidden tab or route mutes [TickerMode], and the timer itself
  /// stops while the app is in the background.
  void syncPoll() {
    final wanted =
        (list?.preparing ?? false) && TickerMode.valuesOf(context).enabled;
    if (wanted && poll == null) {
      poll = RaftForegroundPeriodic(_pollEvery, () => unawaited(reload()));
    } else if (!wanted) {
      poll?.dispose();
      poll = null;
    }
  }

  Future<void> reload() async {
    if (!mounted) return;
    final identity = _readFor = _identity, ticket = ++_ticket;
    DataExportList? read;
    var failed = false;
    try {
      read = await w.client.listDataExports(widget.mount);
    } catch (_) {
      // A list that cannot be read keeps what is shown, and shows nothing
      // when there was nothing (Web fails closed to `off`).
      failed = true;
    }
    if (!mounted || ticket != _ticket || identity != _identity) {
      return;
    }
    if (!failed || list == null) {
      final next = read != null && read.available ? read : null;
      setState(() {
        list = next;
        _settled = true;
      });
    }
    syncPoll();
  }

  @override
  Widget build(BuildContext context) {
    final shown = list;
    // Data export off here: an emailed link still lands on the page; its
    // parameters come off the address (Web useDataExportList).
    if (_settled && shown == null) takeDataExportLink(w, widget.mount);
    return widget.builder(
      context,
      shown == null ? null : DataExportView(list: shown, reload: reload),
    );
  }
}

/// The export rows and the Export button of one mount. Web writes this card
/// once per mount (`DataExportCard` for the person, `ExportCard` for the
/// server); [title] and [description] are what each mount calls itself.
class DataExportCard extends StatefulWidget {
  const DataExportCard({
    super.key,
    required this.controller,
    required this.mount,
    required this.view,
    required this.title,
    required this.description,
    required this.cooldownNotice,
    required this.scope,
    this.keyPrefix = 'data-export',
    this.files,
    this.now,
  });

  final WorkspaceController controller;
  final DataExportMount mount;
  final DataExportView view;

  /// The row's own words, localized by the caller: "Export my data",
  /// "Export server data".
  final String title;
  final String description;

  /// What it says while the wait is on, with `{date}` for its end.
  final String cooldownNotice;

  /// The dialog that asks for the scope and the proof.
  final DataExportScopeStep scope;

  /// `data-export` or `server-data-export`, the Web test ids.
  final String keyPrefix;
  final AttachmentFiles? files;
  final DateTime Function()? now;

  @override
  State<DataExportCard> createState() => _DataExportCardState();
}

class _DataExportCardState extends State<DataExportCard> {
  WorkspaceController get w => widget.controller;
  RaftForegroundPeriodic? tick;
  bool visible = true;

  /// The wait ends while the page stays open (Web `useNow`): a minute tick
  /// runs only while there is a wait and the page is shown.
  void syncTick() {
    final waiting =
        dataExportCooldownUntil(
          widget.view.list.nextAllowedAt,
          (widget.now ?? DateTime.now)(),
        ) !=
        null;
    if (visible && waiting) {
      tick ??= RaftForegroundPeriodic(const Duration(minutes: 1), () {
        if (!mounted) return;
        setState(() {});
        syncTick();
      });
    } else {
      tick?.dispose();
      tick = null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    visible = TickerMode.valuesOf(context).enabled;
    syncTick();
  }

  @override
  void didUpdateWidget(DataExportCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    syncTick();
  }

  @override
  void dispose() {
    tick?.dispose();
    super.dispose();
  }

  Future<void> ask() async {
    final created = await showDataExportRequest(
      context,
      controller: w,
      mount: widget.mount,
      title: widget.title,
      scope: widget.scope,
    );
    if (created == true) await widget.view.reload();
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.view.list;
    final rows = dataExportRowsOf(list);
    // The emailed link's export (Web useLinkedDataExport): marked, brought
    // into view once, and the link taken off the address.
    final took = takeDataExportLink(w, widget.mount);
    final linked = linkedDataExport(w, widget.mount);
    final until = dataExportCooldownUntil(
      list.nextAllowedAt,
      (widget.now ?? DateTime.now)(),
    );
    final preparing = list.preparing;
    return RaftListRowGroup(
      children: [
        RaftListRow(
          variant: RaftListRowVariant.plain,
          interactive: false,
          children: [
            Expanded(
              child: _WordsAndButtons(
                words: RaftListRowBody(
                  children: [
                    RaftListRowTitle(widget.title),
                    RaftListRowDescription(widget.description, wrap: true),
                    if (until != null && !preparing)
                      RaftListRowDescription(
                        key: ValueKey('${widget.keyPrefix}-cooldown'),
                        raftFormat(context, widget.cooldownNotice, {
                          'date': dataExportDay(
                            agentTimeFormatter(context, w),
                            until,
                          ),
                        }),
                        wrap: true,
                      ),
                  ],
                ),
                buttons: [
                  RaftButton(
                    key: ValueKey('${widget.keyPrefix}-request'),
                    label: raftText(context, 'Export'),
                    tone: RaftButtonRecipeVariant.outline,
                    // One in flight at a time, and not until the wait is over.
                    onPressed: preparing || until != null
                        ? null
                        : () => unawaited(ask()),
                  ),
                ],
              ),
            ),
          ],
        ),
        for (final item in rows)
          DataExportRowTile(
            key: ValueKey('data-export-row-${item.id}'),
            controller: w,
            mount: widget.mount,
            item: item,
            linked: item.id == linked,
            reveal: took && item.id == linked,
            reload: widget.view.reload,
            files: widget.files,
          ),
      ],
    );
  }
}

/// Where an export's parts are saved. On Android the document the person
/// picked exists before the part arrives, so a part that does not finish
/// (stopped, cut off) takes its empty or half document away with it.
AttachmentFiles dataExportFiles({
  Dio? dio,
  Future<Directory> Function()? stagingDirectory,
  bool? androidSave,
}) => AttachmentFiles(
  dio: dio,
  stagingDirectory: stagingDirectory,
  androidSave: androidSave,
  discardIncompleteDestination: true,
);

/// One export: what it is doing, Download for each part, and Delete.
class DataExportRowTile extends StatefulWidget {
  const DataExportRowTile({
    super.key,
    required this.controller,
    required this.mount,
    required this.item,
    required this.reload,
    this.linked = false,
    this.reveal = false,
    this.files,
  });

  final WorkspaceController controller;
  final DataExportMount mount;
  final DataExportItem item;

  /// The export the emailed link named: the row is marked (Web `selected`).
  final bool linked;

  /// The link was just taken: the row comes to the middle of the page once
  /// it is laid out (Web `scrollIntoView({ block: "center" })`).
  final bool reveal;
  final Future<void> Function() reload;
  final AttachmentFiles? files;

  @override
  State<DataExportRowTile> createState() => _DataExportRowTileState();
}

class _DataExportRowTileState extends State<DataExportRowTile> {
  WorkspaceController get w => widget.controller;
  DataExportItem get item => widget.item;

  /// The parts being saved. A large export comes in several, and Web offers
  /// each on its own: one being written does not take the others away.
  final saving = <int>{};

  /// Stops the parts still coming when the row goes: their file would not be
  /// written (`authorized`), so the rest of a large archive is not fetched.
  /// It stops the request, the zip a server streams, and a signed link's
  /// transfer alike.
  final cancellation = UploadCancellation();

  /// Why the last download or delete failed. It ends with the export's
  /// status (a part that could not be downloaded says nothing once the
  /// export has expired), and when the next download or delete starts.
  late final failure = CauseNotice(scope: () => item.status);

  @override
  void initState() {
    super.initState();
    if (widget.reveal) revealOnce();
  }

  @override
  void didUpdateWidget(DataExportRowTile old) {
    super.didUpdateWidget(old);
    if (widget.reveal && !old.reveal) revealOnce();
  }

  void revealOnce() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    unawaited(
      Scrollable.ensureVisible(context, alignment: .5, duration: Duration.zero),
    );
  });

  Future<void> download(DataExportVolume volume) async {
    if (!saving.add(volume.index)) return;
    setState(failure.clear);
    final name = dataExportFileName(widget.mount, item, volume.index);
    // The part is the account's (or the server's) it was asked under: once
    // the row is gone, the download stopped, or another account or server is
    // open, no save dialog opens and nothing is written.
    final identity = dataExportFence(w, widget.mount);
    bool current() =>
        mounted &&
        !cancellation.cancelled &&
        identity == dataExportFence(w, widget.mount);
    try {
      final answer = await w.client.downloadDataExportVolume(
        widget.mount,
        item.id,
        volume.index,
        cancellation: cancellation,
      );
      if (!current()) {
        if (answer case DataExportDownloadStream(:final bytes)) {
          unawaited(bytes.listen(null).cancel());
        }
        return;
      }
      final files = widget.files ?? dataExportFiles();
      final saved = switch (answer) {
        // Object storage signed a link that works for five minutes: the file
        // is written from it, as any other download the person asked for.
        DataExportDownloadLink(:final url) => await files.save(
          url: url,
          filename: name,
          mimeType: 'application/zip',
          cancel: cancellation.cancelToken,
          authorized: current,
          onProgress: (_, _) {},
        ),
        // A server that keeps files on its own disk streams the zip itself:
        // it is written as it comes, then saved where the person chooses.
        DataExportDownloadStream(:final bytes) => await files.saveStream(
          bytes: bytes,
          filename: name,
          mimeType: 'application/zip',
          authorized: current,
        ),
      };
      if (!mounted || !current()) return;
      // Null is the save dialog closed: nothing downloaded, nothing to say.
      if (saved != null) {
        showRaftToast(
          context,
          raftFormat(context, 'Saved {name}', {'name': name}),
          tone: RaftToastRecipeTone.success,
        );
      }
    } catch (error) {
      if (!mounted) return;
      // A sign-in under a day old may not download either: say that, not
      // "try again" (Web `dataExport.downloadSessionTooNew`).
      final tooNew =
          DataExportRefusal.of(error).kind ==
          DataExportRefusalKind.sessionTooNew;
      setState(
        () => failure.raise(
          tooNew
              ? raftText(
                  context,
                  "You signed in on this device less than a day ago. To keep your data safe, download from a device you've been signed in on for at least a day, or try again tomorrow.",
                )
              : raftText(context, "Couldn't download it. Try again."),
        ),
      );
    } finally {
      saving.remove(volume.index);
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    cancellation.cancel();
    super.dispose();
  }

  Future<void> confirmDelete() async {
    await adminConfirm(
      context,
      title: raftText(context, 'Delete this export?'),
      message: raftText(
        context,
        "The archive is deleted now, and can't be downloaded again.",
      ),
      confirmLabel: raftText(context, 'Delete'),
      loadingLabel: raftText(context, 'Deleting…'),
      confirmKey: ValueKey('data-export-delete-confirm-${item.id}'),
      onConfirm: () async {
        // The row may be gone by now: a re-read saw it deleted elsewhere.
        if (mounted) setState(failure.clear);
        try {
          await w.client.deleteDataExport(widget.mount, item.id);
        } catch (error) {
          // The row's own sentence, never the server's: Web shows
          // `dataExport.deleteFailed` whatever the refusal says, and a server
          // sentence would reach a Chinese reader in English.
          logUserError(error, where: 'data export delete');
          if (mounted) {
            setState(
              () => failure.raise(
                raftText(context, "Couldn't delete it. Try again."),
              ),
            );
          }
        }
        await widget.reload();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final parts = item.volumes;
    final times = agentTimeFormatter(context, w);
    return RaftListRow(
      variant: RaftListRowVariant.plain,
      interactive: false,
      selected: widget.linked,
      topRule: true,
      children: [
        Expanded(
          child: _WordsAndButtons(
            words: RaftListRowBody(
              children: [
                RaftListRowTitle(
                  raftFormat(context, 'Export of {date}', {
                    'date': dataExportDay(times, item.createdAt),
                  }),
                ),
                RaftListRowDescription(
                  dataExportStatusLine(context, times, widget.mount, item),
                  wrap: true,
                ),
                if (failure.message case final text?)
                  RaftErrorBanner(text, small: true, bold: true),
              ],
            ),
            buttons: [
              if (item.status == DataExportStatus.ready)
                for (final volume in parts)
                  RaftButton(
                    key: ValueKey(
                      'data-export-download-${item.id}-${volume.index}',
                    ),
                    label: parts.length > 1
                        ? raftFormat(context, 'Part {n}', {
                            'n': '${volume.index}',
                          })
                        : raftText(context, 'Download'),
                    tone: RaftButtonRecipeVariant.outline,
                    size: RaftButtonRecipeSize.sm,
                    busy: saving.contains(volume.index),
                    onPressed: saving.contains(volume.index)
                        ? null
                        : () => unawaited(download(volume)),
                  ),
              RaftButton(
                key: ValueKey('data-export-delete-${item.id}'),
                label: raftText(context, 'Delete'),
                tone: RaftButtonRecipeVariant.ghost,
                size: RaftButtonRecipeSize.sm,
                onPressed: () => unawaited(confirmDelete()),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A row's words and its buttons. The buttons wrap among themselves (Web
/// `flex flex-wrap items-center justify-end gap-2`), beside the words and
/// never wider than half the row; on a phone, or with large text, they go
/// under the words, so the words always keep the row's width.
class _WordsAndButtons extends StatelessWidget {
  const _WordsAndButtons({required this.words, required this.buttons});

  final Widget words;
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final under =
          constraints.maxWidth < 480 ||
          MediaQuery.textScalerOf(context).scale(16) > 16 * 1.3;
      final wrapped = Wrap(
        alignment: under ? WrapAlignment.start : WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: RaftSpace.x2,
        runSpacing: RaftSpace.x2,
        children: buttons,
      );
      return under
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: RaftSpace.x2,
              children: [words, wrapped],
            )
          // Equal flex: the buttons take at most half the row, the words
          // the other half.
          : Row(
              spacing: RaftSpace.x3,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: words),
                Flexible(child: wrapped),
              ],
            );
    },
  );
}
