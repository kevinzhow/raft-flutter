part of 'components.dart';

extension _RaftComposerExpansion on _RaftComposerState {
  void applyFormat(TextEditingValue Function(TextEditingValue) op) {
    if (composing) return;
    controller.value = op(controller.value);
  }

  void toggleExpanded() {
    if (composing) return;
    if (expanded) {
      closeExpanded();
    } else {
      openExpanded();
    }
  }

  bool get submitReady =>
      widget.enabled &&
      widget.canSend &&
      !sending &&
      !widget.submitBusy &&
      !composing &&
      (controller.text.trim().isNotEmpty || widget.hasAttachments);

  void openExpanded() {
    if (expanded ||
        !presentationActive ||
        !widget.enabled ||
        composing ||
        sending ||
        widget.submitBusy) {
      return;
    }
    final route = raftPresentedRoute<void>(
      context,
      policy: RaftPresentationPolicy.editor,
      label: raftText(context, 'Collapse editor'),
      dialogMaxWidth: RaftComposerExpandedView.dialogMaxWidth,
      dialogMaxHeight: RaftComposerExpandedView.dialogMaxHeight,
      dialogFillsHeight: true,
      sheetFillsHeight: true,
      content: (routeContext, form) => Material(
        type: MaterialType.transparency,
        child: _expandedContent(form),
      ),
    );
    expandedRoute = route;
    controller.styled = true;
    expansion = route.completed.whenComplete(_expandedClosed);
    unawaited(Navigator.of(context, rootNavigator: true).push(route));
    rebuild();
    updateSuggestionPortal(defer: true);
  }

  Widget _expandedContent(RaftSurfaceForm form) => ListenableBuilder(
    listenable: Listenable.merge([controller, expandedChanges]),
    builder: (context, _) {
      final t = RaftTokens.of(context);
      final phone = form != RaftSurfaceForm.dialog;
      final recipe = RaftComposerRecipe(t, desktop: !phone, bottomSafeInset: 0);
      final mac = switch (Theme.of(context).platform) {
        TargetPlatform.macOS || TargetPlatform.iOS => true,
        _ => false,
      };
      return RaftComposerExpandedView(
        form: form,
        title: widget.hint,
        controller: controller,
        onCollapse: closeExpanded,
        attachments: widget.attachments,
        previewBuilder: widget.previewBuilder,
        editor: LayoutBuilder(
          builder: (context, box) => OverlayPortal(
            controller: expandedPortal,
            overlayChildBuilder: (_) =>
                suggestionPopup(recipe, box.maxWidth, link: expandedLink),
            child: CompositedTransformTarget(
              link: expandedLink,
              child: buildEditorField(context, recipe, expanded: true),
            ),
          ),
        ),
        footer: (recipe) => RaftComposerActionRow(
          recipe: recipe,
          enabled: widget.enabled,
          busy: sending || widget.submitBusy,
          onImagePick: widget.onImagePick,
          onAttach: widget.onAttach,
          taskAction: widget.taskAction,
          submitTooltip: widget.submitTooltip,
          spinner: widget.submitSpinner,
          submitEnabled: submitReady,
          onSend: send,
          inset: const EdgeInsets.fromLTRB(
            RaftComposerExpandedLayout.pad,
            0,
            RaftComposerExpandedLayout.pad,
            RaftComposerExpandedLayout.gap,
          ),
          hint: phone || RaftInteraction.of(context).touch
              ? null
              : raftText(
                  context,
                  mac
                      ? 'Enter adds a line · Cmd+Enter sends'
                      : 'Enter adds a line · Ctrl+Enter sends',
                ),
        ),
      );
    },
  );

  void closeExpanded() {
    final route = expandedRoute;
    if (route == null || !route.isActive) return;
    if (route.isCurrent) {
      route.navigator?.pop();
    } else {
      route.navigator?.removeRoute(route);
    }
  }

  void _expandedClosed() {
    expansion = null;
    expandedRoute = null;
    if (!mounted) return;
    if (composing) controller.clearComposing();
    controller.styled = false;
    updateSuggestionPortal();
    rebuild();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !expanded && presentationActive && widget.enabled) {
        focus.requestFocus();
      }
    });
  }

  void closeExpandedAfterDispose() {
    final route = expandedRoute;
    if (route == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route.isActive) route.navigator?.removeRoute(route);
    });
  }

  void queueExpandedRefresh() {
    if (expandedRefreshQueued) return;
    expandedRefreshQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      expandedRefreshQueued = false;
      if (mounted && expanded) expandedChanges.value++;
    });
  }
}
