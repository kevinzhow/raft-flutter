import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import '../platform/clipboard_attachments.dart';

bool Function() _fence(
  WorkspaceController w,
  bool thread,
  bool Function() active,
) {
  final scope = w.draftScope(thread: thread),
      generation = w.messageDomain.ledger.generation;
  return () =>
      active() &&
      generation == w.messageDomain.ledger.generation &&
      scope == w.draftScope(thread: thread);
}

Future<void> _attach(
  BuildContext context,
  WorkspaceController w,
  List<ComposerFile> files, {
  required bool thread,
  required bool Function() current,
}) {
  if (files.isEmpty || !context.mounted || !current()) return Future.value();
  return w.attachSelection(
    files,
    thread: thread,
    text: (key, args) => raftFormat(context, key, args),
  );
}

Future<bool> pasteComposerAttachments(
  BuildContext context,
  WorkspaceController w, {
  required bool thread,
  required bool Function() active,
  ClipboardAttachments clipboard = const ClipboardAttachments(),
}) async {
  if (!active()) return false;
  final current = _fence(w, thread, active);
  final files = await clipboard.read();
  if (files.isEmpty) return false;
  if (context.mounted) {
    await _attach(context, w, files, thread: thread, current: current);
  }
  return true;
}

void insertComposerContent(
  BuildContext context,
  WorkspaceController w,
  KeyboardInsertedContent content, {
  required bool thread,
  required bool Function() active,
}) {
  final bytes = content.data;
  if (!active() || bytes == null || bytes.isEmpty) return;
  _attach(
    context,
    w,
    [(name: insertedName(content), bytes: bytes)],
    thread: thread,
    current: _fence(w, thread, active),
  );
}

String insertedName(KeyboardInsertedContent content) {
  final segments = Uri.tryParse(content.uri)?.pathSegments ?? const [];
  final base = segments.where((s) => s.isNotEmpty).lastOrNull ?? 'image';
  if (base.contains('.')) return base;
  final subtype = content.mimeType.split('/').last.toLowerCase();
  final extension = switch (subtype) {
    'jpeg' => 'jpg',
    'svg+xml' => 'svg',
    '' => 'bin',
    _ => subtype,
  };
  return '$base.$extension';
}

class ComposerFileDropTarget extends StatefulWidget {
  const ComposerFileDropTarget({
    super.key,
    required this.controller,
    required this.thread,
    required this.active,
    required this.child,
    this.dropSupported,
  });
  final WorkspaceController controller;
  final bool thread;

  final bool Function() active;
  final Widget child;

  final bool? dropSupported;
  @override
  State<ComposerFileDropTarget> createState() => _ComposerFileDropTargetState();
}

class _ComposerFileDropTargetState extends State<ComposerFileDropTarget> {
  WorkspaceController get w => widget.controller;
  bool dragging = false, enabled = false;

  bool get dropSupported =>
      widget.dropSupported ??
      (Platform.isLinux || Platform.isMacOS || Platform.isWindows);

  void setDragging(bool value) {
    if (dragging == value) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      dragging = value;
      return;
    }
    setState(() => dragging = value);
  }

  bool active() => mounted && enabled && widget.active();

  Future<void> drop(DropDoneDetails details) async {
    final thread = widget.thread;
    final current = _fence(w, thread, active);
    if (details.error != null) {
      // ignore: raft_lints/avoid_imperative_notice_state -- Drop notices (unreadable drop, skipped folders): composer notice store; ends with the composer visit, the next accepted send, or the next selection's decision (Web handleDrop/setError).
      w.setComposerError(
        raftText(context, "Couldn't read dropped files"),
        thread: thread,
      );
      return;
    }
    final bookmarks = [
      for (final item in details.files)
        if (Platform.isMacOS && (item.extraAppleBookmark?.isNotEmpty ?? false))
          item.extraAppleBookmark!,
    ];
    for (final bookmark in bookmarks) {
      await DesktopDrop.instance.startAccessingSecurityScopedResource(
        bookmark: bookmark,
      );
    }
    final ({List<ComposerFile> files, int folders}) read;
    try {
      read = await readLocalFileEntries([
        for (final item in details.files) item.path,
      ]);
    } finally {
      for (final bookmark in bookmarks) {
        await DesktopDrop.instance.stopAccessingSecurityScopedResource(
          bookmark: bookmark,
        );
      }
    }
    if (!mounted || !current()) return;
    if (read.folders > 0) {
      // ignore: raft_lints/avoid_imperative_notice_state -- Drop notices (unreadable drop, skipped folders): composer notice store; ends with the composer visit, the next accepted send, or the next selection's decision (Web handleDrop/setError).
      w.setComposerError(
        raftText(
          context,
          read.files.isEmpty
              ? "Folders can't be uploaded — drag individual files instead."
              : 'Folders were skipped — only individual files can be uploaded.',
        ),
        thread: thread,
      );
    }
    await _attach(context, w, read.files, thread: thread, current: current);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = this.enabled =
        dropSupported &&
        widget.active() &&
        (ModalRoute.of(context)?.isCurrent ?? true) &&
        Visibility.of(context);
    return DropTarget(
      enable: enabled,
      onDragEntered: (_) => setDragging(true),
      onDragExited: (_) => setDragging(false),
      onDragDone: (details) {
        setDragging(false);
        if (active()) drop(details);
      },
      child: Stack(
        children: [
          widget.child,
          if (enabled && dragging)
            const Positioned.fill(child: RaftComposerDropOverlay()),
        ],
      ),
    );
  }
}
