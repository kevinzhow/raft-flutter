import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show SchedulerPhase;

import 'agent_avatar_picker.dart' show RaftAvatarDiscardConfirmation;
import 'overlays/dialog.dart' show showRaftDialog;

import 'design_primitives.dart';
import 'icons.dart';
import 'dialog_card.dart' show RaftCloseButton, RaftTextSteps, raftCssTextStyle;
import 'presentation.dart';
import 'raft/blink_snap.dart';
import 'raft/ui_tokens.dart' show RaftTokensUi;
import 'settings_layout.dart' show RaftSpace;
import 'sheet.dart';
import 'system_inset.dart';
import 'tap_slop.dart';
import 'theme.dart';

class RaftFormFrame extends InheritedWidget {
  const RaftFormFrame({super.key, required this.form, required super.child});
  final RaftSurfaceForm form;

  static RaftSurfaceForm? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RaftFormFrame>()?.form;

  static bool sheetOf(BuildContext context) =>
      maybeOf(context) == RaftSurfaceForm.sheet;

  static bool framedOf(BuildContext context) => maybeOf(context) != null;

  @override
  bool updateShouldNotify(RaftFormFrame oldWidget) => form != oldWidget.form;
}

Widget _formContent(
  WidgetBuilder builder,
  RaftSurfaceForm form,
  bool guardUnsaved,
) {
  final content = RaftFormFrame(
    form: form,
    child: Builder(builder: builder),
  );
  return Material(
    type: MaterialType.transparency,
    child: guardUnsaved ? RaftUnsavedGuard(child: content) : content,
  );
}

RaftPresentedRoute<T> raftFormRoute<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  RaftPresentationPolicy policy = RaftPresentationPolicy.form,
  RouteSettings? routeSettings,
  bool dismissible = true,
  bool dragDismissible = true,
  bool guardUnsaved = true,
  String? label,
  double dialogMaxWidth = 560,
  double sheetInitialSize = RaftSheetMetrics.largeDetent,
}) => raftPresentedRoute<T>(
  context,
  policy: policy,
  content: (_, form) => _formContent(builder, form, guardUnsaved),
  routeSettings: routeSettings,
  dismissible: dismissible,
  dragDismissible: dragDismissible,
  label: label,
  dialogMaxWidth: dialogMaxWidth,
  scrollDialogSurface: true,
  sheetInitialSize: sheetInitialSize,
);

Future<T?> showRaftForm<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  RaftPresentationPolicy policy = RaftPresentationPolicy.form,
  RouteSettings? routeSettings,
  bool dismissible = true,
  bool dragDismissible = true,
  bool guardUnsaved = true,
  String? label,
  double dialogMaxWidth = 560,
  double sheetInitialSize = RaftSheetMetrics.largeDetent,
}) => Navigator.of(context, rootNavigator: true).push(
  raftFormRoute<T>(
    context,
    builder: builder,
    policy: policy,
    routeSettings: routeSettings,
    dismissible: dismissible,
    dragDismissible: dragDismissible,
    guardUnsaved: guardUnsaved,
    label: label,
    dialogMaxWidth: dialogMaxWidth,
    sheetInitialSize: sheetInitialSize,
  ),
);

class RaftUnsavedGuard extends StatefulWidget {
  const RaftUnsavedGuard({super.key, required this.child});
  final Widget child;

  static RaftUnsavedGuardState? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_GuardScope>()?.state;

  @override
  State<RaftUnsavedGuard> createState() => RaftUnsavedGuardState();
}

class RaftUnsavedGuardIgnore extends StatelessWidget {
  const RaftUnsavedGuardIgnore({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => child;
}

class _GuardScope extends InheritedWidget {
  const _GuardScope({required this.state, required super.child});
  final RaftUnsavedGuardState state;
  @override
  bool updateShouldNotify(_GuardScope old) => false;
}

class RaftUnsavedGuardState extends State<RaftUnsavedGuard> {
  final _initial = <TextEditingController, String>{};
  final _checks = <bool Function()>{};
  bool _dirty = false, _asking = false, _bypass = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_scan);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scan());
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_scan);
    for (final controller in _initial.keys) {
      controller.removeListener(_refresh);
    }
    super.dispose();
  }

  void watch(bool Function() dirty) => _checks.add(dirty);
  void unwatch(bool Function() dirty) => _checks.remove(dirty);
  void recheck() => _refresh();

  void _scan() {
    if (!mounted) return;
    final seen = <TextEditingController>{};
    void visit(Element element) {
      final widget = element.widget;
      if (widget is RaftUnsavedGuardIgnore) return;
      if (widget is EditableText && !widget.readOnly) {
        seen.add(widget.controller);
      }
      element.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
    for (final gone in _initial.keys.where((c) => !seen.contains(c)).toList()) {
      gone.removeListener(_refresh);
      _initial.remove(gone);
    }
    for (final controller in seen) {
      if (_initial.containsKey(controller)) continue;
      _initial[controller] = controller.text;
      controller.addListener(_refresh);
    }
    _refresh();
  }

  bool get _changed =>
      _initial.entries.any((e) => e.key.text != e.value) ||
      _checks.any((check) => check());

  void rebase(TextEditingController controller) {
    if (_initial.containsKey(controller)) {
      _initial[controller] = controller.text;
    }
  }

  void _refresh() {
    if (!mounted) return;
    if (WidgetsBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
      return;
    }
    final dirty = _changed;
    if (dirty != _dirty) setState(() => _dirty = dirty);
  }

  void requestClose(VoidCallback close) {
    if (!_changed) return close();
    unawaited(
      _confirm().then((discard) => discard ? closeWithoutAsking(close) : null),
    );
  }

  void closeWithoutAsking(VoidCallback close) {
    _bypass = true;
    close();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bypass = false);
  }

  Future<bool> _confirm() async {
    if (_asking) return false;
    _asking = true;
    final discard = await showRaftDialog<bool>(
      context: context,
      builder: (dialog) => RaftAvatarDiscardConfirmation(
        onKeep: () => Navigator.pop(dialog, false),
        onDiscard: () => Navigator.pop(dialog, true),
      ),
    );
    _asking = false;
    return discard == true && mounted;
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_dirty,
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) return;
      if (_bypass) {
        Navigator.of(context).pop();
      } else if (_changed) {
        requestClose(() => Navigator.of(context).pop());
      }
    },
    child: _GuardScope(state: this, child: widget.child),
  );
}

VoidCallback? raftExplicitClose(BuildContext context, VoidCallback? close) {
  if (close == null) return null;
  final guard = RaftUnsavedGuard.maybeOf(context);
  return guard == null ? close : () => guard.closeWithoutAsking(close);
}

VoidCallback? raftGuardedClose(BuildContext context, VoidCallback? close) {
  if (close == null) return null;
  final guard = RaftUnsavedGuard.maybeOf(context);
  return guard == null ? close : () => guard.requestClose(close);
}

Future<V?> showRaftWindow<V>(
  BuildContext context,
  WidgetBuilder builder, {
  bool modal = false,
  bool form = false,
}) => form
    ? showRaftForm<V>(context, builder: builder)
    : modal
    ? showRaftDialog<V>(context: context, modal: true, builder: builder)
    : showRaftDialog<V>(
        context: context,
        barrierDismissible: false,
        builder: builder,
      );

class RaftFormSheet extends StatelessWidget {
  const RaftFormSheet({
    super.key,
    required this.title,
    required this.onClose,
    required this.body,
    this.footer,
    this.titleGlyph,
    this.closeButton,
    this.commit,
    this.showHandle = true,
    this.headerColor,
    this.insetBodyViewport = false,
  });

  final String title;
  final VoidCallback? onClose;
  final Widget body;

  final Widget? footer;

  final RaftGlyph? titleGlyph;

  final Widget? closeButton;

  final Widget? commit;

  final bool showHandle;
  final Color? headerColor;
  final bool insetBodyViewport;

  Widget _closeAction(BuildContext context) =>
      closeButton ??
      RaftCloseButton(onPressed: raftGuardedClose(context, onClose));

  static const _closeFace = RaftMetrics.buttonSm;
  static const _titleLines = 2, _glyph = 18.0;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style = showHandle
        ? raftCssTextStyle(
            family: t.headingFont,
            step: RaftTextSteps.lg,
            weight: FontWeight.w700,
            color: t.ink,
          )
        : t.scale(t.typeSlot('headline'));
    final text = title;
    final scaler = MediaQuery.textScalerOf(context);
    if (commit != null) {
      return _narrowSheet(context, t, style);
    }
    return LayoutBuilder(
      builder: (context, box) {
        final painter =
            TextPainter(
              text: TextSpan(text: text, style: style),
              textDirection: Directionality.of(context),
              textScaler: scaler,
              maxLines: _titleLines,
            )..layout(
              maxWidth:
                  box.maxWidth -
                  RaftSpace.x4 * 3 -
                  _closeFace -
                  (titleGlyph == null ? 0 : _glyph + RaftSpace.x4),
            );
        final textHeight = painter.height;
        painter.dispose();
        final extent =
            (textHeight > _closeFace ? textHeight : _closeFace) +
            RaftSpace.x2 * 2;
        return RaftSheet(
          header: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: RaftSpace.x4,
              vertical: RaftSpace.x2,
            ),
            child: Row(
              spacing: RaftSpace.x4,
              children: [
                if (titleGlyph != null)
                  RaftIcon(titleGlyph!, size: _glyph, color: t.ink),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      text,
                      maxLines: _titleLines,
                      overflow: TextOverflow.ellipsis,
                      style: style,
                    ),
                  ),
                ),
                _closeAction(context),
              ],
            ),
          ),
          headerExtent: extent,
          padding: const EdgeInsets.fromLTRB(
            RaftSpace.x4,
            0,
            RaftSpace.x4,
            RaftSpace.x4,
          ),
          body: RaftTapSlopHost(child: body),
          footer: footer == null
              ? null
              : Padding(
                  padding: const EdgeInsets.fromLTRB(
                    RaftSpace.x4,
                    RaftSpace.x2,
                    RaftSpace.x4,
                    RaftSpace.x2,
                  ),
                  child: footer,
                ),
        );
      },
    );
  }

  Widget _narrowSheet(BuildContext context, RaftTokens t, TextStyle style) {
    final scaler = MediaQuery.textScalerOf(context);
    final painter = TextPainter(
      text: TextSpan(text: title, style: style),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final line = painter.height;
    painter.dispose();
    final bar = showHandle
        ? RaftMetrics.panelHeader
        : RaftLayoutMetrics.shellHeaderHeight(
            t,
            MediaQuery.sizeOf(context).height,
          );
    final extent = math.max(
      bar,
      math.max(line, _closeFace) + RaftSpace.x2 * 2 + 1,
    );
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final iconInset = showHandle
        ? 0.0
        : (t.size('css.bar-button-size', fallback: 44) -
                  t.size('css.control-icon-size', fallback: 22)) /
              2;
    final headerPadding = EdgeInsetsDirectional.only(
      start: RaftSpace.x4 - iconInset,
      end: RaftSpace.x4,
    );
    final seam = ColoredBox(color: t.colors['line-seam']!);
    return RaftSheet(
      showHandle: showHandle,
      headerColor: headerColor,
      insetBodyViewport: insetBodyViewport,
      header: Column(
        key: const ValueKey('raft-form-sheet-head'),
        children: [
          Expanded(
            child: Padding(
              padding: headerPadding,
              child: Row(
                spacing: RaftSpace.x2,
                children: [
                  _closeAction(context),
                  if (titleGlyph != null)
                    RaftIcon(titleGlyph!, size: _glyph, color: t.ink),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: style,
                      ),
                    ),
                  ),
                  ?commit,
                ],
              ),
            ),
          ),
          SizedBox(
            key: const ValueKey('raft-form-sheet-head-seam'),
            height: 1,
            width: double.infinity,
            child: showHandle ? seam : RaftBlinkSnap(child: seam),
          ),
        ],
      ),
      headerExtent: extent,
      padding: EdgeInsets.fromLTRB(
        RaftSpace.x4,
        RaftSpace.x4,
        RaftSpace.x4,
        keyboard
            ? RaftSpace.x4
            : math.max(RaftSpace.x4, raftBottomInset(context)),
      ),
      body: RaftTapSlopHost(child: body),
    );
  }
}
