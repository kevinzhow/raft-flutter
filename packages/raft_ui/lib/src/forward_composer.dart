import 'raft/checkbox.dart' show RaftCheckbox;
import 'raft/ui_tokens.dart';
import 'hover_region.dart';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'raft_underline.dart';
import 'attachment_card.dart';
import 'attachment_transfer.dart';
import 'avatar_content.dart';
import 'components.dart';
import 'design_primitives.dart';
import 'error_presentation.dart' show RaftErrorBanner;
import 'form_controls.dart' show RaftTextInput;
import 'icons.dart';
import 'list_items.dart' show RaftSectionEyebrow;

import 'localization.dart';
import 'message_body.dart';
import 'mounted_avatar_recipe.dart';
import 'rich_card_tokens.dart';
import 'system_inset.dart';
import 'status_bar.dart';
import 'theme.dart';
import 'token_geometry.dart';

Color? _hintColor(RaftTokens t) =>
    t.colors['foreground-hint'] ?? t.colors['foreground-muted'];

TextStyle _forwardHeading(
  RaftTokens t, {
  double size = 12,
  double? line,
  Color? color,
  bool even = false,
}) => TextStyle(
  fontFamily: t.headingFont,
  fontSize: size,
  height: line == null ? null : line / size,
  fontWeight: FontWeight.w700,
  color: color ?? t.strong,
  leadingDistribution: even ? TextLeadingDistribution.even : null,
);

Widget _listenTransfer(
  ValueListenable<RaftTransferProgress?>? listenable,
  Widget Function(RaftTransferProgress? value) build,
) => listenable == null
    ? build(null)
    : ValueListenableBuilder<RaftTransferProgress?>(
        valueListenable: listenable,
        builder: (_, value, _) => build(value),
      );

class RaftForwardPage extends StatelessWidget {
  const RaftForwardPage({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final canvas = RaftTokens.of(context).colors['layer-canvas']!;
    return RaftStatusBarHost(
      fallback: canvas,
      expand: true,
      child: Material(
        color: canvas,
        child: DefaultTextHeightBehavior(
          textHeightBehavior: raftCssTextHeightBehavior,
          child: Padding(
            padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
            child: MediaQuery(
              data: media.removeViewInsets(removeBottom: true),
              child: SafeArea(bottom: false, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class RaftForwardPageHeader extends StatelessWidget {
  const RaftForwardPageHeader({
    super.key,
    required this.leading,
    required this.title,
    required this.subtitle,
    this.trailing,
  });
  final Widget leading;
  final String title, subtitle;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return RaftStatusBarSource(
      color: t.colors['layer-canvas']!,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: t.colors['line-hairline']!)),
        ),
        child: Row(
          spacing: 12,
          children: [
            leading,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: _forwardHeading(t, size: 16, line: 24, even: true),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: t.monoFont,
                      fontSize: 12,
                      height: 16 / 12,
                      color: t.colors['foreground-muted'],
                      leadingDistribution: TextLeadingDistribution.even,
                    ),
                  ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

class RaftForwardIconAction extends StatelessWidget {
  const RaftForwardIconAction({
    super.key,
    required this.glyph,
    required this.tooltip,
    this.onPressed,
    this.accent = false,
  });
  final RaftGlyph glyph;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool accent;
  @override
  Widget build(BuildContext context) => RaftIconButton(
    glyph: glyph,
    visualSize: 28,
    minimumTargetSize: 28,
    glyphSize: 14,
    variant: accent ? RaftControlVariant.accent : RaftControlVariant.outline,
    tooltip: tooltip,
    onPressed: onPressed,
  );
}

class RaftForwardTextAction extends StatelessWidget {
  const RaftForwardTextAction({
    super.key,
    required this.label,
    this.onPressed,
    this.selected = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool selected;
  @override
  Widget build(BuildContext context) => RaftControl(
    variant: selected ? RaftControlVariant.accent : RaftControlVariant.outline,
    visualHeight: 28,
    minimumTargetSize: 28,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    onPressed: onPressed,
    child: Text(label),
  );
}

class RaftForwardTargetsBody extends StatelessWidget {
  const RaftForwardTargetsBody({
    super.key,
    required this.search,
    required this.label,
    this.rows = const [],
    this.itemBuilder,
    this.itemCount,
    this.labelAction,
    this.leading = const [],
    this.pickerLayout = false,
  });

  final List<Widget> leading;
  final Widget search;
  final String label;
  final Widget? labelAction;
  final List<Widget> rows;
  final IndexedWidgetBuilder? itemBuilder;
  final int? itemCount;
  final bool pickerLayout;
  @override
  Widget build(BuildContext context) {
    final labelStyle = _forwardHeading(RaftTokens.of(context), line: 16);
    final side = pickerLayout ? 4.0 : 0.0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in [...leading, search])
            Padding(padding: const EdgeInsets.only(bottom: 12), child: item),
          Padding(
            padding: EdgeInsets.fromLTRB(side, 0, side, pickerLayout ? 4 : 8),
            child: SizedBox(
              height: 24,
              child: DefaultTextStyle.merge(
                style: labelStyle,
                child: Row(
                  children: [
                    Expanded(
                      child: pickerLayout
                          ? RaftSectionEyebrow(label)
                          : Text(label, style: labelStyle),
                    ),
                    ?labelAction,
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: raftScrollPadding(
                context,
                const EdgeInsets.only(bottom: 20),
              ),
              itemCount: itemCount ?? rows.length,
              itemBuilder: itemBuilder ?? (_, index) => rows[index],
              separatorBuilder: (_, _) =>
                  SizedBox(height: pickerLayout ? 2 : 6),
            ),
          ),
        ],
      ),
    );
  }
}

class RaftForwardLinkAction extends StatelessWidget {
  const RaftForwardLinkAction({super.key, required this.label, this.onTap});
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) =>
      GestureDetector(onTap: onTap, child: RaftUnderlinedText(label));
}

class RaftForwardSearchStatus extends StatelessWidget {
  const RaftForwardSearchStatus({
    super.key,
    this.loading = false,
    this.message,
    this.retryLabel,
    this.onRetry,
  });
  final bool loading;
  final String? message, retryLabel;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final hint = _forwardHeading(
      t,
      color: onRetry != null ? t.colors['foreground-muted'] : _hintColor(t),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: loading
          ? const Center(child: RaftSpinner())
          : Column(
              spacing: 8,
              children: [
                Text(message ?? '', textAlign: TextAlign.center, style: hint),
                if (onRetry != null)
                  RaftControl(
                    variant: RaftControlVariant.outline,
                    visualHeight: 24,
                    minimumTargetSize: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    onPressed: onRetry,
                    child: Text(retryLabel ?? ''),
                  ),
              ],
            ),
    );
  }
}

class RaftForwardTargetBadge extends StatelessWidget {
  const RaftForwardTargetBadge({
    super.key,
    required this.glyph,
    required this.label,
  });
  final RaftGlyph glyph;
  final String label;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final color = _hintColor(t);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        RaftIcon(glyph, size: 10, color: color),
        Text(label, style: _forwardHeading(t, size: 10, color: color)),
      ],
    );
  }
}

Widget raftForwardTargetIcon({
  required String name,
  String type = 'channel',
  bool agent = false,
  String? pixelKey,
  String? uploadedUrl,
  String? gravatarUrl,
  RaftMountedAvatarContext avatarContext = RaftMountedAvatarContext.compactList,
}) {
  if (type == 'dm' || type == 'human' || type == 'agent') {
    final isAgent = agent || type == 'agent';
    return RaftAvatar(
      name: name,
      size: avatarContext == RaftMountedAvatarContext.compactRow ? 27 : 20,
      kind: isAgent ? RaftAvatarKind.agent : RaftAvatarKind.human,
      mountedContext: avatarContext,
      content: RaftAvatarContent(
        name: name,
        kind: isAgent
            ? RaftAvatarContentKind.agent
            : RaftAvatarContentKind.human,
        pixelKey: isAgent ? pixelKey ?? 'robot' : null,
        uploadedUrl: uploadedUrl,
        gravatarUrl: gravatarUrl,
        fallback: RaftMountedAvatarFallback(
          avatarContext: avatarContext,
          identity: isAgent
              ? RaftMountedAvatarIdentity.agent
              : RaftMountedAvatarIdentity.human,
          gravatar: gravatarUrl != null,
        ),
      ),
    );
  }
  return RaftIcon(switch (type) {
    'joint' => RaftGlyph.gitBranch,
    'private' => RaftGlyph.lock,
    _ => RaftGlyph.hash,
  }, size: 14);
}

class RaftForwardPreviewStep extends StatelessWidget {
  const RaftForwardPreviewStep({
    super.key,
    required this.previewLabel,
    required this.preview,
    this.noteLabel,
    this.note,
    this.send,
    this.action,
    this.warnings = const [],
    this.hint,
    this.error,
  }) : assert(action != null || (noteLabel != null && note != null));
  final String previewLabel;
  final String? noteLabel, hint, error;
  final Widget preview;
  final Widget? note, send, action;
  final List<Widget> warnings;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final label = _forwardHeading(t, line: 16, even: true);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final warning in warnings)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: warning,
                ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(previewLabel, style: label),
              ),
              preview,
              if (hint case final hint?)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    hint,
                    style: label.copyWith(color: _hintColor(t)),
                  ),
                ),
            ],
          ),
        ),
        RaftBottomInsetSurface(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: t.colors['layer-panel'],
            border: Border(top: BorderSide(color: t.colors['line-hairline']!)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (action == null) ...[
                Text(noteLabel!, style: label),
                const SizedBox(height: 6),
              ],
              if (error case final error?) ...[
                RaftErrorBanner(error, small: true, bold: true),
                const SizedBox(height: 8),
              ],
              if (action case final action?)
                action
              else if (send case final send?)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 8,
                  children: [
                    Expanded(child: note!),
                    send,
                  ],
                )
              else
                note!,
            ],
          ),
        ),
      ],
    );
  }
}

class RaftForwardTargetRow extends StatefulWidget {
  const RaftForwardTargetRow({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.checkbox,
    this.checkboxDisabled = false,
    this.unavailable = false,
    this.pickerLayout = false,
    this.trailing,
    this.onTap,
  });
  final Widget icon;
  final String label;
  final bool selected, checkbox, unavailable, pickerLayout, checkboxDisabled;
  final Widget? trailing;
  final VoidCallback? onTap;
  @override
  State<RaftForwardTargetRow> createState() => _RaftForwardTargetRowState();
}

class _RaftForwardTargetRowState extends State<RaftForwardTargetRow> {
  bool hovered = false;
  @override
  Widget build(BuildContext context) {
    final picker = widget.pickerLayout;
    final activate = widget.unavailable || widget.checkboxDisabled
        ? null
        : widget.onTap;
    final t = RaftTokens.of(context);
    final fill = picker
        ? (hovered && activate != null
              ? t.colors['fill-subtle']!
              : Colors.transparent)
        : widget.unavailable
        ? t.colors['fill-muted']!.withValues(
            alpha: t.colors['fill-muted']!.a * .4,
          )
        : t.colors[widget.selected
              ? 'primary-soft'
              : hovered
              ? 'fill-muted'
              : 'layer-panel']!;
    final gap = picker ? 12.0 : 8.0;
    return FocusableActionDetector(
      enabled: activate != null,
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            activate?.call();
            return null;
          },
        ),
      },
      child: Semantics(
        button: !widget.checkbox,
        checked: widget.checkbox ? widget.selected : null,
        enabled: activate != null,
        onTap: activate,
        label: widget.label,
        excludeSemantics: true,
        child: RaftHoverRegion(
          cursor: activate == null
              ? SystemMouseCursors.forbidden
              : SystemMouseCursors.click,
          onEnter: (_) => setState(() => hovered = true),
          onExit: (_) => setState(() => hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: activate,
            excludeFromSemantics: true,
            child: Opacity(
              opacity: widget.unavailable ? .5 : 1,
              child: Container(
                constraints: picker
                    ? const BoxConstraints(minHeight: 44)
                    : null,
                padding: picker
                    ? const EdgeInsets.symmetric(horizontal: 8, vertical: 6)
                    : const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: fill,
                  border: picker
                      ? null
                      : Border.all(color: t.colors['line-muted']!),
                  borderRadius: picker
                      ? t.corner('radius.control', fallback: 8)
                      : BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    if (widget.checkbox) ...[
                      ExcludeFocus(
                        child: IgnorePointer(
                          child: RaftCheckbox(
                            value: widget.selected,
                            onChanged: widget.checkboxDisabled ? null : (_) {},
                          ),
                        ),
                      ),
                      SizedBox(width: gap),
                    ],
                    widget.icon,
                    SizedBox(width: gap),
                    Expanded(
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: picker
                            ? t.scale(
                                t.typeSlot('subhead'),
                                weight: widget.selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: t.ui.foreground,
                              )
                            : _forwardHeading(
                                t,
                                size: 14,
                                line: 20,
                                even: true,
                              ),
                      ),
                    ),
                    if (widget.trailing case final trailing?) ...[
                      const SizedBox(width: 8),
                      trailing,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RaftForwardSearchInput extends StatelessWidget {
  const RaftForwardSearchInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.placeholder,
    required this.onChanged,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final String placeholder;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => RaftTextInput(
    controller: controller,
    focusNode: focusNode,
    hintText: placeholder,
    onChanged: onChanged,
    autofocus: true,
    leadingGlyph: RaftGlyph.search,
  );
}

class RaftForwardServerChips extends StatelessWidget {
  const RaftForwardServerChips({
    super.key,
    required this.semanticLabel,
    required this.names,
    required this.selected,
    required this.onSelected,
  });
  final String semanticLabel, selected;
  final Map<String, String> names;
  final ValueChanged<String>? onSelected;
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: semanticLabel,
    child: SizedBox(
      height: 28,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: names.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (_, index) {
          final entry = names.entries.elementAt(index);
          return RaftForwardTextAction(
            key: ValueKey('forward-server-${entry.key}'),
            label: entry.value,
            selected: entry.key == selected,
            onPressed: onSelected == null ? null : () => onSelected!(entry.key),
          );
        },
      ),
    ),
  );
}

enum RaftForwardShareFileState { ready, waiting, copying, failed }

class RaftForwardShareFile {
  const RaftForwardShareFile({
    required this.filename,
    required this.mimeType,
    this.sizeBytes,
    this.state = RaftForwardShareFileState.ready,
    this.transfer,
    this.error,
  });
  final String filename, mimeType;
  final int? sizeBytes;
  final RaftForwardShareFileState state;
  final ValueListenable<RaftTransferProgress?>? transfer;
  final String? error;
}

class RaftForwardShareFileStatus extends StatelessWidget {
  const RaftForwardShareFileStatus({super.key, required this.file});
  final RaftForwardShareFile file;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final recipe = RaftTransferRecipe(t);
    final mono = RaftTypography.mono(t, size: 11, line: 14, color: t.muted);
    Widget status(Widget bar, String text, {Color? color}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        bar,
        Text(
          text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: color == null ? mono : mono.copyWith(color: color),
        ),
      ],
    );
    return switch (file.state) {
      RaftForwardShareFileState.ready => const SizedBox.shrink(),
      RaftForwardShareFileState.waiting => status(
        const RaftTransferBar(value: 0, style: RaftTransferBarStyle.inline),
        raftText(context, 'Waiting'),
      ),
      RaftForwardShareFileState.copying => _listenTransfer(file.transfer, (
        value,
      ) {
        final resolved = (value ?? RaftTransferProgress.connecting)
            .withFallbackTotal(file.sizeBytes);
        final fraction = resolved.fraction;
        final label = resolved.waiting
            ? raftText(context, 'Preparing…')
            : fraction == null
            ? resolved.sizeLabel
            : '${resolved.sizeLabel} · ${(fraction * 100).floor()}%';
        return status(
          RaftTransferBar(value: fraction, style: RaftTransferBarStyle.inline),
          label,
        );
      }),
      RaftForwardShareFileState.failed => Semantics(
        liveRegion: true,
        child: status(
          const RaftTransferBar(
            failed: true,
            style: RaftTransferBarStyle.inline,
          ),
          file.error ?? '',
          color: recipe.dangerText,
        ),
      ),
    };
  }
}

class RaftForwardSharePreview extends StatelessWidget {
  const RaftForwardSharePreview({
    super.key,
    required this.header,
    this.count,
    this.text,
    this.files = const [],
  });
  final String header;
  final String? count, text;
  final List<RaftForwardShareFile> files;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final recipe = ForwardedSnapshotRecipe(
      t,
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
    );
    final viewportWidth = MediaQuery.sizeOf(context).width;
    final hasText = text != null && text!.isNotEmpty;
    final attachmentWidth = RaftAttachmentRecipe(t).size.width;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: recipe.maxWidth),
        child: Container(
          decoration: recipe.decoration,
          padding: recipe.inset,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                decoration: recipe.headerDecoration,
                padding: recipe.headerInset(viewportWidth),
                child: Row(
                  children: [
                    RaftIcon(
                      RaftGlyph.share2,
                      size: 12,
                      color: recipe.header.color,
                    ),
                    const SizedBox(width: 4),
                    Text(header, style: recipe.header),
                    if (count case final count?) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          count,
                          style: recipe.count.copyWith(height: 16.5 / 11),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              DecoratedBox(
                decoration: recipe.contentDecoration,
                child: Padding(
                  padding: recipe.itemInset,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (hasText)
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: recipe.collapsedHeight,
                          ),
                          child: SingleChildScrollView(
                            primary: false,
                            physics: const NeverScrollableScrollPhysics(),
                            child: RaftMessageBody(
                              content: text!,
                              foregroundColor: recipe.semantic.prose,
                              exportMode: true,
                            ),
                          ),
                        ),
                      if (files.isNotEmpty)
                        Padding(
                          padding: EdgeInsets.only(top: hasText ? 6 : 0),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final file in files)
                                SizedBox(
                                  width: attachmentWidth,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    mainAxisSize: MainAxisSize.min,
                                    spacing: 4,
                                    children: [
                                      RaftAttachmentCard(
                                        onOpen: null,
                                        filename: file.filename,
                                        mimeType:
                                            file.mimeType.startsWith('image/')
                                            ? 'application/octet-stream'
                                            : file.mimeType,
                                        sizeBytes: file.sizeBytes,
                                        exportMode: true,
                                      ),
                                      if (file.state !=
                                          RaftForwardShareFileState.ready)
                                        RaftForwardShareFileStatus(file: file),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RaftForwardWait {
  const RaftForwardWait({
    required this.label,
    this.progress,
    this.onCancel,
    this.failed = false,
  });
  final String label;
  final ValueListenable<RaftTransferProgress?>? progress;
  final VoidCallback? onCancel;
  final bool failed;
}

class RaftForwardContinueAction extends StatelessWidget {
  const RaftForwardContinueAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.busyLabel,
    this.wait,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final String? busyLabel;
  final RaftForwardWait? wait;
  @override
  Widget build(BuildContext context) {
    final control = LayoutBuilder(
      builder: (context, box) => RaftControl(
        variant: RaftControlVariant.accent,
        visualWidth: box.maxWidth,
        busy: busy,
        onPressed: onPressed,
        semanticLabel: busy ? busyLabel ?? label : null,
        child: busy
            ? Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  const RaftSpinner(),
                  Flexible(
                    child: Text(
                      busyLabel ?? label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              )
            : Text(label),
      ),
    );
    final wait = this.wait;
    if (wait == null) return control;
    final t = RaftTokens.of(context);
    final recipe = RaftTransferRecipe(t);
    final mono = RaftTypography.mono(
      t,
      size: 12,
      line: 16,
      color: wait.failed ? recipe.dangerText : t.muted,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Semantics(
          liveRegion: true,
          child: _listenTransfer(
            wait.progress,
            (value) => RaftTransferBar(
              failed: wait.failed,
              value: value?.fraction,
              style: RaftTransferBarStyle.inline,
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: _listenTransfer(
                wait.progress,
                (value) => Text(
                  value == null || value.waiting
                      ? wait.label
                      : '${wait.label} · ${value.sizeLabel}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: mono,
                ),
              ),
            ),
            if (wait.onCancel != null)
              RaftTextButton(
                label: raftText(context, 'Cancel'),
                glyph: RaftGlyph.x,
                onPressed: wait.onCancel,
                visualHeight: 32,
              ),
          ],
        ),
        control,
      ],
    );
  }
}
