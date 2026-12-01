import 'package:flutter/widgets.dart';

import 'banner.dart';
import 'design_primitives.dart' show RaftTypography;
import 'dialog_card.dart';
import 'icons.dart';
import 'localization.dart';
import 'panel_layout.dart' show RaftCssText;
import 'recipes/button_variants.g.dart';
import 'theme.dart';
import 'toast.dart';

class RaftUserError implements Exception {
  const RaftUserError(this.message, {this.suffix = ''});
  final String message;

  final String suffix;
  @override
  String toString() => message;
}

const raftGenericErrorText = 'Could not complete that. Try again.';

typedef RaftErrorFormatter = String Function(Object error, {String? fallback});

String raftDefaultErrorText(Object error, {String? fallback}) {
  if (error is RaftUserError && error.message.trim().isNotEmpty) {
    return error.message.trim();
  }
  return fallback ?? raftGenericErrorText;
}

class RaftErrorScope extends InheritedWidget {
  const RaftErrorScope({super.key, required this.format, required super.child});
  final RaftErrorFormatter format;

  static RaftErrorFormatter of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RaftErrorScope>()?.format ??
      raftDefaultErrorText;

  @override
  bool updateShouldNotify(RaftErrorScope old) => format != old.format;
}

String raftErrorMessage(
  BuildContext context,
  Object error, {
  String? fallback,
}) =>
    raftText(context, RaftErrorScope.of(context)(error, fallback: fallback)) +
    (error is RaftUserError ? error.suffix : '');

class RaftErrorBanner extends StatelessWidget {
  const RaftErrorBanner(
    this.message, {
    super.key,
    this.small = false,
    this.onRetry,
    this.retryLabel = 'Try again',
    this.bold = false,
  });
  final String message;
  final bool small;
  final VoidCallback? onRetry;
  final String retryLabel;

  final bool bold;

  @override
  Widget build(BuildContext context) => RaftBanner(
    status: RaftBannerRecipeStatus.warning,
    size: small ? RaftBannerRecipeSize.sm : RaftBannerRecipeSize.md,
    description: message,
    descriptionWeight: bold ? FontWeight.w700 : null,
    action: onRetry == null
        ? null
        : RaftRecipeButton(
            label: raftText(context, retryLabel),
            variant: RaftButtonRecipeVariant.outline,
            size: RaftButtonRecipeSize.sm,
            onPressed: onRetry,
          ),
  );
}

class RaftLoadError extends StatelessWidget {
  const RaftLoadError(
    this.message, {
    super.key,
    this.onRetry,
    this.retryLabel = 'Retry',
    this.expand = true,
    this.onDark = false,
    this.actions = const [],
  });
  final String message;

  final List<RaftLoadErrorAction> actions;

  final bool onDark;
  final VoidCallback? onRetry;
  final String retryLabel;

  final bool expand;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: true,
          child: RaftCssText(
            raftText(context, message),
            textAlign: TextAlign.center,
            style: RaftTypography.mono(
              t,
              size: 14,
              line: 20,
              color: onDark
                  // ds-allow: text on the black video stage
                  ? const Color(0xBFFFFFFF)
                  : t.muted,
            ),
          ),
        ),
        if (onRetry != null || actions.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (onRetry != null)
                RaftRecipeButton(
                  label: raftText(context, retryLabel),
                  glyph: RaftGlyph.refreshCw,
                  glyphSize: 12,
                  variant: RaftButtonRecipeVariant.outline,
                  size: RaftButtonRecipeSize.sm,
                  onPressed: onRetry,
                ),
              for (final action in actions)
                RaftRecipeButton(
                  key: action.key,
                  label: raftText(context, action.label),
                  glyph: action.glyph,
                  glyphSize: 12,
                  variant: RaftButtonRecipeVariant.outline,
                  size: RaftButtonRecipeSize.sm,
                  onPressed: action.onPressed,
                ),
            ],
          ),
        ],
      ],
    );
    return expand
        ? Center(child: body)
        : ConstraintsTransformBox(
            constraintsTransform: (c) =>
                c.copyWith(minHeight: 0, maxHeight: double.infinity),
            clipBehavior: Clip.hardEdge,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Center(heightFactor: 1, child: body),
            ),
          );
  }
}

class RaftLoadErrorAction {
  const RaftLoadErrorAction({
    required this.label,
    required this.onPressed,
    this.glyph,
    this.key,
  });

  final String label;
  final RaftGlyph? glyph;
  final VoidCallback? onPressed;
  final Key? key;
}

class RaftToastHost extends StatefulWidget {
  const RaftToastHost({super.key, required this.child, this.controller});
  final Widget child;

  final RaftToastController? controller;

  static RaftToastController? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_RaftToastScope>()?.controller;

  @override
  State<RaftToastHost> createState() => _RaftToastHostState();
}

class _RaftToastHostState extends State<RaftToastHost> {
  late final RaftToastController _own = RaftToastController();
  RaftToastController get controller => widget.controller ?? _own;

  late final OverlayEntry _portal = OverlayEntry(
    builder: (_) => RaftToastPortal(controller: controller),
  );

  @override
  void didUpdateWidget(RaftToastHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) _portal.markNeedsBuild();
  }

  @override
  void dispose() {
    _portal
      ..remove()
      ..dispose();
    _own.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _RaftToastScope(
    controller: controller,
    child: Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        Positioned.fill(child: Overlay(initialEntries: [_portal])),
      ],
    ),
  );
}

class _RaftToastScope extends InheritedWidget {
  const _RaftToastScope({required this.controller, required super.child});
  final RaftToastController controller;
  @override
  bool updateShouldNotify(_RaftToastScope old) => controller != old.controller;
}

bool showRaftToast(
  BuildContext context,
  String title, {
  RaftToastRecipeTone tone = RaftToastRecipeTone.error,
  String? description,
  String? actionLabel,
  VoidCallback? onAction,
}) =>
    showRaftToastHandle(
      context,
      title,
      tone: tone,
      description: description,
      actionLabel: actionLabel,
      onAction: onAction,
    ) !=
    null;

RaftToastHandle? showRaftToastHandle(
  BuildContext context,
  String title, {
  RaftToastRecipeTone tone = RaftToastRecipeTone.error,
  String? description,
  String? actionLabel,
  VoidCallback? onAction,
  void Function(RaftToastCloseReason reason)? onClose,
}) => RaftToastHost.maybeOf(context)?.show(
  raftText(context, title),
  description: description == null ? null : raftText(context, description),
  tone: tone,
  actionLabel: actionLabel == null ? null : raftText(context, actionLabel),
  onAction: onAction,
  onClose: onClose,
);

bool showRaftErrorToast(
  BuildContext context,
  Object error, {
  String? fallback,
}) => showRaftToast(
  context,
  RaftErrorScope.of(context)(error, fallback: fallback),
);
