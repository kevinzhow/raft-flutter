import 'reduced_motion.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'attachment_comment_scope.dart';
import 'attachment_lightbox.dart';
import 'icons.dart';
import 'panel_layout.dart' show RaftPanelHeaderBar;
import 'shortcut_platform.dart';
import 'system_inset.dart';
import 'theme.dart';

@immutable
class RaftCommentsSheetControls {
  const RaftCommentsSheetControls({
    required this.expanded,
    required this.onToggle,
  });
  final bool expanded;
  final VoidCallback onToggle;
}

class RaftAttachmentPreviewShell extends StatefulWidget {
  const RaftAttachmentPreviewShell({
    super.key,
    required this.filename,
    required this.onClose,
    required this.child,
    this.onDownload,
    this.onShare,
    this.copyText,
    this.commentsBuilder,
    this.canvas = false,
    this.dark = false,
    this.commentsOpenInitially = false,
    this.page = false,
    this.commentSession,
  });
  final String filename;
  final VoidCallback onClose;
  final VoidCallback? onDownload;

  final VoidCallback? onShare;
  final Widget child;

  final String? copyText;

  final Widget Function(BuildContext context, RaftCommentsSheetControls? sheet)?
  commentsBuilder;
  final bool canvas;

  final bool dark;
  final bool commentsOpenInitially;

  final RaftAttachmentCommentState? commentSession;

  final bool page;
  @override
  State<RaftAttachmentPreviewShell> createState() =>
      _RaftAttachmentPreviewShellState();
}

class _RaftAttachmentPreviewShellState
    extends State<RaftAttachmentPreviewShell> {
  late bool open =
      widget.commentsOpenInitially && widget.commentsBuilder != null;
  late final RaftAttachmentCommentState session =
      widget.commentSession ?? RaftAttachmentCommentState();
  late final bool ownsSession = widget.commentSession == null;

  @override
  void initState() {
    super.initState();
    session
      ..commentMode = open
      ..openPanel = () => setOpen(true);
  }

  @override
  void didUpdateWidget(RaftAttachmentPreviewShell old) {
    super.didUpdateWidget(old);
    if (widget.commentsBuilder == null) {
      open = false;
      mounted_ = false;
      session.commentMode = false;
    }
  }

  @override
  void dispose() {
    session.commentMode = false;
    session.openPanel = null;
    if (ownsSession) session.dispose();
    super.dispose();
  }

  late bool mounted_ = open;
  bool copied = false;

  void setOpen(bool value) => setState(() {
    value = value && widget.commentsBuilder != null;
    open = value;
    session.commentMode = value;
    if (value) mounted_ = true;
  });

  Future<void> copy() async {
    await Clipboard.setData(ClipboardData(text: widget.copyText!));
    if (!mounted) return;
    setState(() => copied = true);
    Future<void>.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= raftLightboxSmBreakpoint;
    final comments = widget.commentsBuilder;
    final bodyColor = widget.dark
        ? Colors.black
        : widget.canvas
        ? (t.colors['layer-canvas-muted']!)
        : t.panel;
    final actions = [
      if (comments != null)
        RaftLightboxIconAction(
          key: const ValueKey('attachment-preview-mode'),
          glyph: RaftGlyph.messageSquareMore,
          label: 'Comment',
          active: open,
          onPressed: () => setOpen(!open),
        ),
      if (widget.copyText != null)
        RaftLightboxIconAction(
          key: const ValueKey('attachment-preview-copy'),
          glyph: copied ? RaftGlyph.check : RaftGlyph.copy,
          label: 'Copy',
          onPressed: copy,
        ),
      if (widget.onShare != null)
        RaftLightboxIconAction(
          key: const ValueKey('attachment-preview-share'),
          glyph: RaftGlyph.share2,
          label: 'Share',
          onPressed: widget.onShare,
        ),
      RaftLightboxIconAction(
        key: const ValueKey('attachment-preview-download'),
        glyph: RaftGlyph.download,
        label: 'Download',
        onPressed: widget.onDownload,
      ),
    ];
    final Widget header = widget.page
        ? RaftPanelHeaderBar(
            title: widget.filename,
            iconSlot: RaftFileTypeBadge(filename: widget.filename),
            iconAlwaysVisible: true,
            onBack: widget.onClose,
            backTooltip: 'Close Preview',
            actions: actions,
          )
        : RaftLightboxHeader(
            title: widget.filename,
            leading: RaftFileTypeBadge(filename: widget.filename),
            borderWidth: 1,
            onClose: widget.onClose,
            actions: actions,
          );
    final rule = 1.0;
    final inset = raftBottomInset(context);
    final titleLine = 16 * MediaQuery.textScalerOf(context).scale(12) / 12;
    final collapsedHeader = math.max(40.0, 16 + math.max(28.0, titleLine));
    final collapsedBar = collapsedHeader + rule + inset;
    final bottomSheet = comments != null && !wide;
    Widget body = ColoredBox(
      color: bodyColor,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomSheet ? collapsedBar : inset),
        child: widget.child,
      ),
    );
    if (comments != null && wide) {
      body = Row(
        children: [
          Expanded(child: body),
          AnimatedContainer(
            duration: raftMotionDuration(
              context,
              const Duration(milliseconds: 300),
            ),
            curve: Curves.easeInOut,
            width: open ? raftLightboxAsideWidth : 0,
            child: !mounted_
                ? null
                : Offstage(
                    offstage: !open,
                    child: RaftLightboxAside(
                      borderWidth: 1,
                      child: comments(context, null),
                    ),
                  ),
          ),
        ],
      );
    }
    Widget? sheet;
    if (bottomSheet) {
      final height = open ? size.height * .45 : collapsedBar;
      sheet = Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: RaftNavigationBarStyle(
          background: t.panel,
          child: AnimatedContainer(
            key: const ValueKey('attachment-comments-sheet'),
            duration: raftMotionDuration(
              context,
              const Duration(milliseconds: 300),
            ),
            curve: Curves.easeInOut,
            height: height,
            decoration: BoxDecoration(
              color: t.panel,
              border: Border(
                top: BorderSide(color: t.colors['line-muted']!, width: rule),
              ),
            ),
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.topLeft,
                minHeight: 0,
                maxHeight: size.height * .45,
                child: SizedBox(
                  height: size.height * .45,
                  child: comments(
                    context,
                    RaftCommentsSheetControls(
                      expanded: open,
                      onToggle: () => setOpen(!open),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    final content = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): widget.onClose,
        SingleActivator(
          LogicalKeyboardKey.keyW,
          control: !usesCommandShortcuts(),
          meta: usesCommandShortcuts(),
        ): widget.onClose,
      },
      child: Focus(
        autofocus: true,
        child: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  Expanded(child: body),
                ],
              ),
              ?sheet,
            ],
          ),
        ),
      ),
    );
    final scoped = RaftAttachmentCommentScope(state: session, child: content);
    return widget.page
        ? Material(color: t.colors['layer-backdrop']!, child: scoped)
        : Dialog.fullscreen(
            backgroundColor: raftLightboxBackdropOf(t),
            child: scoped,
          );
  }
}
