// Web v1.71.2 features/apps/AppPrivateNetworkSection.tsx: private network
// access for an App made on this Server, rendered inside ConnectedAppEditor.
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:raft_ui/raft_ui.dart';

import '../data/app_private_network_access.dart';
import '../data/app_private_network_access_controller.dart';

/// Section status badge label matching Web `AppPrivateNetworkSection.tsx`.
String appPrivateNetworkStatusLabel(
  BuildContext context,
  AppPrivateNetworkState state,
) => switch (state) {
  AppPrivateNetworkState.ineligible ||
  AppPrivateNetworkState.noManifest ||
  AppPrivateNetworkState.off => raftTextKeyed(
    context,
    'Off',
    'settings.connectedApps.privateNetwork.status.off',
    simplifiedChinese: '未开启',
  ),
  AppPrivateNetworkState.allowed => raftTextKeyed(
    context,
    'Allowed',
    'settings.connectedApps.privateNetwork.status.allowed',
    simplifiedChinese: '已允许',
  ),
  AppPrivateNetworkState.notInForce => raftText(context, 'Not in force'),
};

/// Editor body and confirmation dialogs for an App's private network access.
class AppPrivateNetworkSection extends StatelessWidget {
  const AppPrivateNetworkSection({super.key, required this.controller});

  final AppPrivateNetworkAccessController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final view = controller.view;
      if (view == null) return const SizedBox.shrink();
      return _buildView(context, view);
    },
  );

  Widget _buildView(BuildContext context, AppPrivateNetworkAccess view) {
    final t = RaftTokens.of(context);
    final state = view.state;
    final stateKey = ValueKey('private-network-${state.name}');
    if (state == AppPrivateNetworkState.ineligible ||
        state == AppPrivateNetworkState.noManifest) {
      final why = state == AppPrivateNetworkState.noManifest
          ? 'This App has no https agent manifest URL, so there is no address to allow.'
          : view.ineligibleReason == AppPrivateNetworkReason.disabled
          ? 'This App is turned off. Turn it on to allow a private address.'
          : 'Only an App used only on this server can have private network access. This one is shared or published.';
      return KeyedSubtree(
        key: stateKey,
        child: Text(
          raftText(context, why),
          key: const ValueKey('private-network-why'),
          style: t.scale(RaftTypeScale.subhead, color: t.ui.foreground),
        ),
      );
    }
    final grant = view.grant;
    final origin = grant?.origin ?? view.manifestOrigin ?? '';
    final monoStyle = t
        .scale(RaftTypeScale.footnote, color: t.ui.foreground)
        .copyWith(fontFamily: t.monoFont);
    return Column(
      key: stateKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: RaftSpace.x3,
      children: [
        if (state == AppPrivateNetworkState.notInForce)
          _staleBanner(context, view),
        RaftDescriptionList(
          stacked: true,
          rowGap: RaftSpace.x1,
          entries: [
            RaftDescriptionEntry(
              raftText(context, 'App address'),
              origin,
              detailsChild: Text(
                origin,
                key: const ValueKey('private-network-origin'),
                style: monoStyle,
              ),
            ),
            if (grant != null)
              RaftDescriptionEntry(
                raftText(context, 'Address ranges'),
                grant.addressRanges.join(', '),
                detailsChild: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: RaftSpace.x1,
                  children: [
                    Column(
                      key: const ValueKey('private-network-ranges'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      spacing: RaftSpace.x1,
                      children: [
                        for (final range in grant.addressRanges)
                          Text(range, style: monoStyle),
                      ],
                    ),
                    Text(
                      _allowedByText(context, grant),
                      key: const ValueKey('private-network-by'),
                      style: t.scale(
                        RaftTypeScale.caption,
                        color: t.ui.foregroundMuted,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        Wrap(
          spacing: RaftSpace.x2,
          runSpacing: RaftSpace.x2,
          children: [
            if (state == AppPrivateNetworkState.off)
              RaftSettingsRecipeButton(
                key: const ValueKey('private-network-action-allow'),
                label: raftText(context, 'Allow private address'),
                onPressed: controller.busy
                    ? null
                    : () => _openAllow(context, view),
              ),
            if (state == AppPrivateNetworkState.allowed)
              RaftSettingsRecipeButton(
                key: const ValueKey('private-network-action-change'),
                label: raftTextKeyed(
                  context,
                  'Change',
                  'settings.connectedApps.privateNetwork.change',
                  simplifiedChinese: '更改',
                ),
                onPressed: controller.busy
                    ? null
                    : () => _openAllow(context, view),
              ),
            if (state == AppPrivateNetworkState.notInForce && view.canAllow)
              RaftSettingsRecipeButton(
                key: const ValueKey('private-network-action-allow-new'),
                label: raftText(context, 'Allow new address'),
                onPressed: controller.busy
                    ? null
                    : () => _openAllow(context, view),
              ),
            if (grant != null)
              RaftSettingsRecipeButton(
                key: const ValueKey('private-network-action-remove'),
                label: raftTextKeyed(
                  context,
                  'Remove',
                  'settings.connectedApps.privateNetwork.remove',
                  simplifiedChinese: '移除',
                ),
                onPressed: controller.busy
                    ? null
                    : () => _openRemove(context, view),
              ),
          ],
        ),
      ],
    );
  }

  Widget _staleBanner(BuildContext context, AppPrivateNetworkAccess view) {
    final reason = view.staleReason;
    if (reason == AppPrivateNetworkStaleReason.originMoved) {
      final text = raftFormat(
        context,
        "This App's manifest moved to {origin}, so agents don't get this access. Allow the new address, or remove this one.",
        {'origin': view.manifestOrigin ?? ''},
      );
      return RaftBanner(
        key: const ValueKey('private-network-stale'),
        status: RaftBannerRecipeStatus.warning,
        size: RaftBannerRecipeSize.sm,
        live: false,
        title: 'Not in force',
        descriptionBuilder: (style) => Text(text, style: style),
      );
    }
    final description = switch (reason) {
      AppPrivateNetworkStaleReason.disabled => "This App is turned off, so agents don't get this access. Remove it if you no longer need it.",
      AppPrivateNetworkStaleReason.notServerPrivate => "This App is shared or published now, so agents don't get this access. Remove it if you no longer need it.",
      AppPrivateNetworkStaleReason.noManifest => "This App has no https agent manifest URL now, so agents don't get this access. Remove it if you no longer need it.",
      AppPrivateNetworkStaleReason.originMoved => '',
    };
    return RaftBanner(
      key: const ValueKey('private-network-stale'),
      status: RaftBannerRecipeStatus.warning,
      size: RaftBannerRecipeSize.sm,
      live: false,
      title: 'Not in force',
      description: description,
    );
  }

  String _allowedByText(BuildContext context, AppPrivateNetworkGrant grant) {
    final parsed = DateTime.tryParse(grant.updatedAt);
    final date = parsed == null
        ? grant.updatedAt
        : DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
              .format(parsed.toLocal());
    final by = grant.updatedBy;
    return by == null
        ? raftFormat(context, 'Allowed on {date}.', {'date': date})
        : raftFormat(context, 'Allowed by {name} on {date}.', {
            'name': by.name,
            'date': date,
          });
  }

  Future<void> _openAllow(
    BuildContext context,
    AppPrivateNetworkAccess view,
  ) async {
    final origin = view.manifestOrigin;
    if (origin == null) return;
    controller.setRangesText(
      view.grant == null ? '' : view.grant!.addressRanges.join('\n'),
    );
    await showRaftDialog<bool>(
      context: context,
      barrierDismissible: false,
      nestedBackdrop: false,
      builder: (_) => _AllowPrivateNetworkDialog(
        controller: controller,
        initialOrigin: origin,
      ),
    );
  }

  Future<void> _openRemove(
    BuildContext context,
    AppPrivateNetworkAccess view,
  ) async {
    await showRaftDialog<bool>(
      context: context,
      barrierDismissible: false,
      nestedBackdrop: false,
      builder: (_) => _RemovePrivateNetworkDialog(
        controller: controller,
        appName: view.appName,
      ),
    );
  }
}

void _closeDialogRoute(BuildContext context, bool result) {
  final route = ModalRoute.of(context);
  if (route == null || !route.isActive) return;
  final navigator = route.navigator;
  if (route.isCurrent) {
    navigator?.pop(result);
  } else {
    navigator?.removeRoute(route, result);
  }
}

String _typedRangesProblemText(
  BuildContext context,
  AppPrivateNetworkTypedRanges typed,
) => switch (typed.problem) {
  AppPrivateNetworkRangeProblem.empty => raftText(
    context,
    'Enter at least one address range.',
  ),
  AppPrivateNetworkRangeProblem.tooMany => raftFormat(
    context,
    'Enter at most {max} address ranges.',
    {'max': appPrivateNetworkMaxRanges},
  ),
  AppPrivateNetworkRangeProblem.notARange => raftFormat(
    context,
    '{value} is not an address range. Write it as address/prefix, such as 100.64.0.0/10.',
    {'value': typed.value ?? ''},
  ),
  null => '',
};

class _AllowPrivateNetworkDialog extends StatefulWidget {
  const _AllowPrivateNetworkDialog({
    required this.controller,
    required this.initialOrigin,
  });

  final AppPrivateNetworkAccessController controller;
  final String initialOrigin;

  @override
  State<_AllowPrivateNetworkDialog> createState() =>
      _AllowPrivateNetworkDialogState();
}

class _AllowPrivateNetworkDialogState
    extends State<_AllowPrivateNetworkDialog> {
  late String _origin = widget.initialOrigin;
  bool _changed = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared on retry and dropped when the dialog closes.
  String? _rangesError;
  late final TextEditingController _rangesController = TextEditingController(
    text: widget.controller.rangesText,
  );

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _rangesController.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    if (widget.controller.view == null) {
      _closeDialogRoute(context, false);
      return;
    }
    setState(() {});
  }

  Future<void> _confirm() async {
    final typed = readAppPrivateNetworkTypedRanges(_rangesController.text);
    if (!typed.ok) {
      setState(() => _rangesError = _typedRangesProblemText(context, typed));
      return;
    }
    setState(() => _rangesError = null);
    final outcome = await widget.controller.allow(_origin, typed.ranges);
    if (!mounted) return;
    switch (outcome) {
      case AppPrivateNetworkOutcome.allowed:
        _closeDialogRoute(context, true);
      case AppPrivateNetworkOutcome.gone:
        _closeDialogRoute(context, false);
      case AppPrivateNetworkOutcome.originChanged:
        final nextOrigin = widget.controller.changedOrigin;
        if (nextOrigin == null) {
          _closeDialogRoute(context, false);
          return;
        }
        setState(() {
          _origin = nextOrigin;
          _changed = true;
          _rangesError = null;
        });
      case AppPrivateNetworkOutcome.rangesRefused:
        setState(
          () => _rangesError =
              widget.controller.refusal ??
              raftText(
                context,
                "These ranges weren't accepted. Check them and try again.",
              ),
        );
      case AppPrivateNetworkOutcome.cancelled:
        // Step-up closed: keep dialog and typed ranges untouched, no error.
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final monoStyle = t
        .scale(RaftTypeScale.footnote, color: t.ui.foreground)
        .copyWith(fontFamily: t.monoFont);
    return RaftConfirmDialog(
      surfaceKey: const ValueKey('private-network-allow-dialog'),
      confirmKey: const ValueKey('private-network-allow-confirm'),
      size: RaftDialogSize.md,
      plainMessage: true,
      closeOnConfirm: false,
      title: raftText(context, 'Allow a private address?'),
      confirmLabel: raftTextKeyed(
        context,
        'Allow',
        'settings.connectedApps.privateNetwork.dialog.confirm',
        simplifiedChinese: '允许',
      ),
      cancelLabel: raftText(context, 'Cancel'),
      confirmVariant: RaftButtonRecipeVariant.primary,
      onConfirm: _confirm,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: RaftSpace.x3,
        children: [
          if (_changed)
            const RaftBanner(
              key: ValueKey('private-network-changed-meanwhile'),
              status: RaftBannerRecipeStatus.warning,
              size: RaftBannerRecipeSize.sm,
              description: "The App's manifest moved since you opened this. Check the new address before you allow it.",
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: RaftSpace.x1,
            children: [
              Text(
                raftText(context, 'App address'),
                style: t.scale(RaftTypeScale.subhead, color: t.ui.foreground),
              ),
              Text(
                _origin,
                key: const ValueKey('private-network-dialog-origin'),
                style: monoStyle,
              ),
            ],
          ),
          RaftField(
            label: 'Private address ranges',
            hintBuilder: (context, style) => Text(
              raftFormat(
                context,
                'One per line, inside private-use space, such as 100.64.0.0/10 for Tailscale. Up to {max}.',
                {'max': appPrivateNetworkMaxRanges},
              ),
              style: style,
            ),
            error: _rangesError,
            child: RaftTextarea(
              fieldKey: const ValueKey('private-network-ranges-input'),
              controller: _rangesController,
              rows: 3,
              mono: true,
              growsWithScale: true,
              hintText: '100.64.0.0/10',
              invalid: _rangesError != null,
              enabled: !widget.controller.busy,
              onChanged: widget.controller.setRangesText,
            ),
          ),
          Text(
            raftFormat(
              context,
              "Agents on this server's self-hosted Computers will be able to reach {origin} at any address in these ranges, if the Computer's Owner is an owner or admin of this server. Cloud agents won't.",
              {'origin': _origin},
            ),
            key: const ValueKey('private-network-consequence'),
            style: RaftConfirmDialog.messageStyle(t),
          ),
        ],
      ),
    );
  }
}

class _RemovePrivateNetworkDialog extends StatefulWidget {
  const _RemovePrivateNetworkDialog({
    required this.controller,
    required this.appName,
  });

  final AppPrivateNetworkAccessController controller;
  final String appName;

  @override
  State<_RemovePrivateNetworkDialog> createState() =>
      _RemovePrivateNetworkDialogState();
}

class _RemovePrivateNetworkDialogState
    extends State<_RemovePrivateNetworkDialog> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    if (widget.controller.view == null) {
      _closeDialogRoute(context, false);
    }
  }

  @override
  Widget build(BuildContext context) => RaftConfirmDialog(
    surfaceKey: const ValueKey('private-network-remove-dialog'),
    confirmKey: const ValueKey('private-network-remove-confirm'),
    size: RaftDialogSize.sm,
    title: raftText(context, 'Remove private network access?'),
    content: RaftCssText(
      raftFormat(
        context,
        "Agents on this server's self-hosted Computers will no longer reach {app} at a private address.",
        {'app': widget.appName},
      ),
    ),
    confirmLabel: raftTextKeyed(
      context,
      'Remove',
      'settings.connectedApps.privateNetwork.remove',
      simplifiedChinese: '移除',
    ),
    cancelLabel: raftText(context, 'Cancel'),
    confirmVariant: RaftButtonRecipeVariant.warning,
    initialFocusCancel: true,
    onConfirm: widget.controller.remove,
  );
}
