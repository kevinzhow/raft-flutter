import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'copyable_code.dart';
import 'design_primitives.dart';
import 'dialog_card.dart' show RaftCloseButton;
import 'hover_card.dart';
import 'hover_region.dart';
import 'icons.dart';
import 'indicators.dart' show RaftProgressBar;
import 'interaction.dart';
import 'localization.dart';
import 'raft/badge.dart' show RaftBadge;
import 'raft/button.dart' show RaftButton, RaftButtonSize, RaftButtonVariant;
import 'raft/status.dart' show RaftStatus, RaftStatusSize, RaftStatusVariant;
import 'recipe_surface.dart';
import 'recipes/badge.g.dart';
import 'recipes/card.g.dart';
import 'recipes/progress.g.dart';
import 'recipes/status.g.dart';
import 'theme.dart';

@immutable
class RaftRuntimeUsageWindow {
  const RaftRuntimeUsageWindow({
    required this.label,
    required this.status,
    this.percent = 0,
    this.reset,
    this.usedUp = false,
  });
  final String label, status;
  final int percent;
  final String? reset;
  final bool usedUp;
}

@immutable
class RaftRuntimeUsageAccount {
  const RaftRuntimeUsageAccount({
    required this.health,
    this.plan,
    this.identity,
    this.windows = const [],
    this.resetsText,
  });
  final String health;
  final String? plan, identity, resetsText;
  final List<RaftRuntimeUsageWindow> windows;
}

enum RaftRuntimeAuthActionKind {
  none,
  hint,
  unavailable,
  addProvider,
  connectProvider,
  signOut,
  signIn,
}

@immutable
class RaftRuntimeAuthProvider {
  const RaftRuntimeAuthProvider({
    required this.id,
    required this.label,
    required this.detail,
    required this.isKey,
    this.onSignOut,
  });
  final String id, label, detail;
  final bool isKey;
  final VoidCallback? onSignOut;
}

@immutable
class RaftRuntimeAuthData {
  const RaftRuntimeAuthData({
    required this.runtime,
    this.status,
    this.accountText,
    this.perProvider = false,
    this.providerKey = false,
    this.providers = const [],
    this.action = RaftRuntimeAuthActionKind.none,
    this.outlineAction = false,
    this.hint,
    this.unavailableText,
    this.installCommand,
    this.onSignIn,
    this.onSignOut,
    this.onConnectProvider,
  });
  final String runtime;
  final String? status, accountText, hint, unavailableText, installCommand;
  final bool perProvider, providerKey, outlineAction;
  final List<RaftRuntimeAuthProvider> providers;
  final RaftRuntimeAuthActionKind action;
  final VoidCallback? onSignIn, onSignOut, onConnectProvider;
}

@immutable
class RaftRuntimeLimitReset {
  const RaftRuntimeLimitReset({required this.primary, required this.onUse});
  final bool primary;
  final VoidCallback onUse;
}

@immutable
class RaftRuntimeClaudeLimitReset {
  const RaftRuntimeClaudeLimitReset({
    this.onView,
    this.onUseFiveHour,
    this.ownerOnly = false,
  });
  final VoidCallback? onView, onUseFiveHour;
  final bool ownerOnly;
}

@immutable
class RaftRuntimeReadinessNotice {
  const RaftRuntimeReadinessNotice({
    required this.heading,
    required this.body,
    this.linkText,
    this.onOpenLink,
  });
  final String heading, body;
  final String? linkText;
  final VoidCallback? onOpenLink;
}

@immutable
class RaftRuntimeUsageData {
  const RaftRuntimeUsageData({
    required this.provider,
    this.runtimeName,
    this.runtimeId,
    this.version,
    this.loading = false,
    this.loadError = false,
    this.state,
    this.accounts = const [],
    this.updated,
    this.statusText,
    this.refreshing = false,
    this.refreshDisabled = false,
    this.auth,
    this.limitReset,
    this.claudeLimitReset,
    this.readiness,
    this.dialogLabel,
  });

  final String? dialogLabel, provider, runtimeName, runtimeId, version;
  final String? state, updated, statusText;
  final bool loading, loadError, refreshing, refreshDisabled;
  final List<RaftRuntimeUsageAccount> accounts;
  final RaftRuntimeAuthData? auth;
  final RaftRuntimeLimitReset? limitReset;
  final RaftRuntimeClaudeLimitReset? claudeLimitReset;
  final RaftRuntimeReadinessNotice? readiness;

  String get name => runtimeName ?? provider ?? '';
  bool get attention =>
      state == 'stale' ||
      (state == 'fresh' &&
          accounts.any(
            (a) => a.health != 'ok' || a.windows.any((w) => w.status != 'ok'),
          ));
  bool get known =>
      state != null && state != 'missing' && state != 'unsupported';
  bool get signedOut => auth?.status == 'logged_out';
  bool get showsUsage =>
      provider != null && !signedOut && state != 'unsupported';
}

class RaftRuntimeUsageSurface extends StatelessWidget {
  const RaftRuntimeUsageSurface({
    super.key,
    required this.data,
    required this.onRefresh,
    required this.onClose,
  });
  final RaftRuntimeUsageData data;
  final VoidCallback onRefresh, onClose;

  VoidCallback? _dialog(VoidCallback? action) => action == null
      ? null
      : () {
          onClose();
          action();
        };

  static Widget _statusBadge(
    BuildContext context,
    String label,
    bool success, {
    Key? key,
    bool pixel = false,
  }) => RaftBadge(
    key: key,
    label: raftText(context, label),
    appearance: RaftBadgeRecipeAppearance.soft,
    variant: success
        ? RaftBadgeRecipeVariant.success
        : RaftBadgeRecipeVariant.warning,
    leading: pixel
        ? RaftStatus(
            size: RaftStatusSize.md,
            variant: success
                ? RaftStatusVariant.success
                : RaftStatusVariant.warning,
          )
        : null,
  );

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ink = _UsageInk(t);
    final hairline = BorderSide(color: t.colors['line-hairline']!);
    final auth = data.auth;
    final showsUsage = data.showsUsage;
    final authOnly = data.provider == null || data.state == 'unsupported';
    final readiness = data.readiness;
    final surfaceKey = ValueKey(
      data.provider != null
          ? 'runtime-usage-surface-${data.provider!.toLowerCase()}'
          : 'runtime-auth-surface-${data.runtimeId ?? data.name}',
    );
    final header = Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(border: Border(bottom: hairline)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  showsUsage
                      ? raftFormat(context, '{runtime} usage', {
                          'runtime': data.name,
                        })
                      : data.name,
                  key: const ValueKey('runtime-usage-title'),
                  style: ink.sans(14, 20, ink.strong, FontWeight.w900),
                ),
                if (auth != null)
                  _authHeaderLine(
                    context,
                    ink,
                    auth,
                    showsUsage && data.accounts.isNotEmpty,
                    authOnly,
                  ),
                if (data.version?.trim().isNotEmpty == true)
                  Text(
                    data.version!.trim(),
                    key: const ValueKey('runtime-usage-version'),
                    style: ink
                        .sans(10, 15, ink.hint)
                        .copyWith(fontFamily: t.monoFont),
                  ),
                Text(
                  raftText(
                    context,
                    'Visible to server admins and the person who connected this Computer',
                  ),
                  style: ink.sans(11, 16.5, ink.hint),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          RaftCloseButton(onPressed: onClose, tooltip: 'Close runtime usage'),
        ],
      ),
    );
    final bodyChildren = <Widget>[
      if (readiness != null) _readinessNotice(readiness, ink, hairline),
      if (showsUsage)
        _contents(context, ink, hairline)
      else if (auth != null)
        _providerRows(context, ink, auth),
    ];
    final Widget? footer = showsUsage
        ? _actions(context, ink, hairline)
        : switch (_authAction(context, ink, auth)) {
            final action? => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Align(alignment: Alignment.centerLeft, child: action),
            ),
            null => null,
          };
    final Widget? body = switch (bodyChildren.length) {
      0 => null,
      1 => bodyChildren.first,
      _ => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: bodyChildren,
      ),
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedHeight || !constraints.hasBoundedWidth) {
          return Column(
            key: surfaceKey,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [header, ?body, ?footer],
          );
        }
        return SingleChildScrollView(
          child: _PinnedUsageLayout(
            key: surfaceKey,
            maxHeight: constraints.maxHeight,
            header: header,
            body: body == null ? null : SingleChildScrollView(child: body),
            footer: footer,
          ),
        );
      },
    );
  }

  Widget _authHeaderLine(
    BuildContext context,
    _UsageInk ink,
    RaftRuntimeAuthData auth,
    bool usageShowsAccount,
    bool authOnly,
  ) {
    Widget topBadge(
      Key key,
      String label,
      bool success, {
      bool pixel = false,
    }) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: _statusBadge(context, label, success, key: key, pixel: pixel),
      ),
    );
    final status = auth.status;
    if (auth.perProvider) {
      if (status != 'logged_out') return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          raftText(context, 'No provider signed in on this Computer'),
          key: const ValueKey('runtime-auth-no-providers'),
          style: ink.sans(14, 20, ink.muted),
        ),
      );
    }
    if (auth.providerKey) {
      if (status != 'logged_in' && status != 'logged_out') {
        return const SizedBox.shrink();
      }
      final ok = status == 'logged_in';
      return topBadge(
        ValueKey(
          ok
              ? 'runtime-provider-configured'
              : 'runtime-provider-not-configured',
        ),
        ok ? 'Provider configured' : 'No provider configured',
        ok,
        pixel: true,
      );
    }
    if (status == 'logged_out') {
      return topBadge(
        const ValueKey('runtime-auth-logged-out'),
        'Signed out',
        false,
      );
    }
    final account = status == 'logged_in' && !usageShowsAccount
        ? auth.accountText
        : null;
    if (account != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          account,
          key: const ValueKey('runtime-auth-account'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ink.sans(14, 20, ink.strong, FontWeight.w700),
        ),
      );
    }
    if (authOnly && status == 'logged_in') {
      return topBadge(
        const ValueKey('runtime-auth-logged-in'),
        'Signed in',
        true,
      );
    }
    return const SizedBox.shrink();
  }

  Widget _readinessNotice(
    RaftRuntimeReadinessNotice notice,
    _UsageInk ink,
    BorderSide hairline,
  ) => Container(
    key: const ValueKey('runtime-readiness-notice'),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(border: Border(bottom: hairline)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: RaftIcon(
            RaftGlyph.alertTriangle,
            size: 16,
            color: ink.t.colors['warning-strong'],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                notice.heading,
                style: ink.sans(14, 20, ink.strong, FontWeight.w500),
              ),
              const SizedBox(height: 4),
              Text(notice.body, style: ink.sans(14, 20, ink.muted)),
              if (notice.linkText != null) ...[
                const SizedBox(height: 4),
                RaftTextLink(
                  key: const ValueKey('runtime-readiness-link'),
                  label: notice.linkText!,
                  onPressed: notice.onOpenLink,
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );

  Widget _actions(BuildContext context, _UsageInk ink, BorderSide hairline) {
    final limit = data.limitReset;
    final claude = data.claudeLimitReset;
    final authAction = _authAction(context, ink, data.auth);
    RaftButton btn(
      String key,
      String label,
      RaftGlyph? glyph,
      RaftButtonVariant variant,
      VoidCallback? onPressed, {
      bool busy = false,
    }) => RaftButton(
      key: ValueKey(key),
      label: raftText(context, label),
      glyph: glyph,
      busy: busy,
      loadingLabel: raftText(context, label),
      uiVariant: variant,
      uiSize: RaftButtonSize.md,
      onPressed: onPressed,
    );
    return Container(
      key: const ValueKey('runtime-usage-actions'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(border: Border(top: hairline)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              ?authAction,
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  btn(
                    'runtime-usage-refresh',
                    'Refresh',
                    data.refreshing ? null : RaftGlyph.refreshCw,
                    RaftButtonVariant.outline,
                    data.refreshDisabled || data.refreshing ? null : onRefresh,
                    busy: data.refreshing,
                  ),
                  if (limit != null)
                    btn(
                      'runtime-limit-reset-action',
                      'Use a reset',
                      RaftGlyph.timerReset,
                      limit.primary
                          ? RaftButtonVariant.primary
                          : RaftButtonVariant.outline,
                      _dialog(limit.onUse),
                    ),
                  if (claude?.onView != null)
                    btn(
                      'claude-limit-resets-view-action',
                      'View available resets',
                      RaftGlyph.listChecks,
                      RaftButtonVariant.outline,
                      _dialog(claude!.onView),
                    ),
                  if (claude?.onUseFiveHour != null)
                    btn(
                      'claude-limit-reset-five-hour-action',
                      'Use 5-hour reset',
                      RaftGlyph.timerReset,
                      RaftButtonVariant.primary,
                      _dialog(claude!.onUseFiveHour),
                    ),
                ],
              ),
            ],
          ),
          if (claude?.ownerOnly == true)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                raftText(
                  context,
                  'Only the person who connected this Computer can use its Claude resets.',
                ),
                key: const ValueKey('claude-limit-resets-owner-only'),
                style: ink.sans(11, 16.5, ink.hint),
              ),
            ),
          if (data.statusText != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  data.statusText!,
                  key: const ValueKey('runtime-usage-status'),
                  style: ink.sans(11, 16.5, ink.hint),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget? _authAction(
    BuildContext context,
    _UsageInk ink,
    RaftRuntimeAuthData? auth,
  ) {
    if (auth == null) return null;
    RaftButton btn(
      String key,
      String label,
      RaftGlyph glyph,
      RaftButtonVariant variant,
      VoidCallback? action,
    ) => RaftButton(
      key: ValueKey(key),
      label: raftText(context, label),
      glyph: glyph,
      uiVariant: variant,
      uiSize: RaftButtonSize.md,
      onPressed: _dialog(action),
    );
    final provVariant = auth.outlineAction
        ? RaftButtonVariant.outline
        : RaftButtonVariant.primary;
    return switch (auth.action) {
      RaftRuntimeAuthActionKind.none => null,
      RaftRuntimeAuthActionKind.hint => Text(
        auth.hint ?? '',
        key: const ValueKey('runtime-auth-unavailable'),
        style: ink.sans(11, 16.5, ink.hint),
      ),
      RaftRuntimeAuthActionKind.unavailable => Column(
        key: const ValueKey('runtime-auth-cli-unavailable'),
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(auth.unavailableText ?? '', style: ink.sans(11, 16.5, ink.hint)),
          if (auth.installCommand != null) ...[
            const SizedBox(height: 4),
            Text(
              raftText(context, 'On macOS or Linux:'),
              style: ink.sans(11, 16.5, ink.hint),
            ),
            const SizedBox(height: 4),
            RaftCopyableCode(
              auth.installCommand!,
              codeKey: const ValueKey('runtime-auth-install-line'),
            ),
          ],
        ],
      ),
      RaftRuntimeAuthActionKind.addProvider => btn(
        'runtime-auth-add-provider',
        'Add provider',
        RaftGlyph.plus,
        provVariant,
        auth.onSignIn,
      ),
      RaftRuntimeAuthActionKind.connectProvider => btn(
        'runtime-auth-connect-provider',
        'Connect provider',
        RaftGlyph.keyRound,
        provVariant,
        auth.onConnectProvider,
      ),
      RaftRuntimeAuthActionKind.signOut => btn(
        'runtime-auth-sign-out',
        'Sign out',
        RaftGlyph.logOut,
        RaftButtonVariant.ghost,
        auth.onSignOut,
      ),
      RaftRuntimeAuthActionKind.signIn => btn(
        'runtime-auth-sign-in',
        'Sign in',
        RaftGlyph.logIn,
        RaftButtonVariant.primary,
        auth.onSignIn,
      ),
    };
  }

  Widget _providerRows(
    BuildContext context,
    _UsageInk ink,
    RaftRuntimeAuthData auth,
  ) {
    if (!auth.perProvider ||
        auth.status != 'logged_in' ||
        auth.providers.isEmpty) {
      return const SizedBox.shrink();
    }
    final t = ink.t;
    return Padding(
      key: const ValueKey('runtime-auth-providers'),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Column(
        children: [
          for (final p in auth.providers)
            Padding(
              key: ValueKey('runtime-auth-provider-${p.id}'),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: t.colors['fill-muted'],
                      borderRadius: RaftShapes.field(t),
                    ),
                    child: RaftIcon(
                      p.isKey ? RaftGlyph.keyRound : RaftGlyph.userRound,
                      size: 16,
                      color: ink.muted,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ink.sans(14, 20, ink.strong, FontWeight.w600),
                        ),
                        Text(p.detail, style: ink.sans(12, 16, ink.muted)),
                      ],
                    ),
                  ),
                  if (p.onSignOut != null)
                    RaftButton(
                      key: ValueKey('runtime-auth-provider-sign-out-${p.id}'),
                      label: raftText(context, p.isKey ? 'Remove' : 'Sign out'),
                      glyph: p.isKey ? null : RaftGlyph.logOut,
                      uiVariant: RaftButtonVariant.ghost,
                      uiSize: RaftButtonSize.md,
                      onPressed: _dialog(p.onSignOut),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _contents(BuildContext context, _UsageInk ink, BorderSide divider) {
    final t = ink.t;
    const pad = EdgeInsets.symmetric(horizontal: 16, vertical: 20);
    if (data.loading && data.state == null) {
      return Padding(
        padding: pad,
        child: Text(
          raftText(context, 'Reading cached snapshot…'),
          style: ink.sans(14, 20, ink.muted),
        ),
      );
    }
    if (data.loadError && data.state == null) {
      final warn = t.colors['warning-strong']!;
      return Padding(
        padding: pad,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: RaftIcon(RaftGlyph.alertTriangle, size: 16, color: warn),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                raftText(context, 'Cached usage could not be read.'),
                style: ink.sans(14, 20, warn),
              ),
            ),
          ],
        ),
      );
    }
    if (!data.known) {
      return Padding(
        padding: pad,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              raftText(context, 'No snapshot yet'),
              style: ink.sans(14, 20, ink.strong, FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              raftText(
                context,
                'Usage shows here once this Computer reports it. Provider credentials never leave it.',
              ),
              style: ink.sans(12, 16, ink.muted),
            ),
          ],
        ),
      );
    }
    final stale = data.state == 'stale';
    return ColoredBox(
      color: stale ? t.colors['fill-muted']! : Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (stale)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: t.colors['warning-soft'],
                border: Border(bottom: divider),
              ),
              child: Text(
                raftText(
                  context,
                  'Stale snapshot · every value below is last known',
                ),
                style: ink.sans(11, 16.5, ink.strong, FontWeight.w700),
              ),
            ),
          for (final (i, account) in data.accounts.indexed)
            Container(
              decoration: BoxDecoration(
                border: i == 0 ? null : Border(top: divider),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: _account(context, ink, account),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(border: Border(top: divider)),
            child: Text(
              raftFormat(context, 'Updated {updated}', {
                'updated': data.updated ?? raftText(context, 'recently'),
              }),
              style: ink.sans(11, 16.5, ink.hint),
            ),
          ),
        ],
      ),
    );
  }

  Widget _account(
    BuildContext context,
    _UsageInk ink,
    RaftRuntimeUsageAccount account,
  ) {
    final t = ink.t;
    final ok = account.health == 'ok';
    final healthWord = switch (account.health) {
      'ok' => 'ok',
      'rate_limited' => 'used up',
      'reauth_required' => 'reauth required',
      'unsupported' => 'unsupported',
      _ => 'error',
    };
    final note = switch (account.health) {
      'unsupported' => null,
      'error' => 'Cached usage could not be read.',
      'reauth_required' => 'Sign in again on this Computer. Last-known percentages are hidden until the provider authenticates.',
      _ => '',
    };
    final resets = account.resetsText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    account.plan ?? raftText(context, 'Runtime account'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ink.sans(14, 20, ink.strong, FontWeight.w700),
                  ),
                  if (account.identity != null || resets != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          if (account.identity != null)
                            Flexible(
                              child: Text(
                                account.identity!,
                                key: const ValueKey(
                                  'runtime-account-masked-label',
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ink
                                    .sans(10, 15, ink.hint)
                                    .copyWith(fontFamily: t.monoFont),
                              ),
                            ),
                          if (account.identity != null && resets != null)
                            Container(
                              width: 1,
                              height: 12,
                              margin: const EdgeInsets.symmetric(horizontal: 8),
                              color: t.colors['line-hairline'],
                            ),
                          if (resets != null)
                            Text(
                              resets,
                              key: const ValueKey(
                                'runtime-account-limit-resets',
                              ),
                              style: ink.sans(11, 16.5, ink.muted),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            _statusBadge(context, healthWord, ok, pixel: true),
          ],
        ),
        if (note == null)
          const SizedBox.shrink()
        else if (note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              raftText(context, note),
              style: ink.sans(12, 16, ink.muted),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, window) in account.windows.indexed)
                  Padding(
                    padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
                    child: _window(context, ink, window),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _window(
    BuildContext context,
    _UsageInk ink,
    RaftRuntimeUsageWindow window,
  ) {
    Widget headerRow(Widget trailing) => Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 2,
      children: [
        Text(
          window.label,
          style: ink.sans(12, 16, ink.strong, FontWeight.w600),
        ),
        trailing,
      ],
    );
    if (window.status == 'parse_unavailable') {
      return headerRow(
        Text(
          raftText(context, 'Usage unavailable'),
          style: ink.sans(12, 16, ink.t.colors['warning-strong']!),
        ),
      );
    }
    final reset = window.reset;
    final value = window.usedUp
        ? (reset == null
              ? raftText(context, 'Used up')
              : raftFormat(context, 'Used up · back {reset}', {'reset': reset}))
        : (reset == null
              ? raftFormat(
                  context,
                  '{percent}% used · reset time unavailable',
                  {'percent': window.percent},
                )
              : raftFormat(context, '{percent}% used · resets {reset}', {
                  'percent': window.percent,
                  'reset': reset,
                }));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        headerRow(
          Text(
            value,
            textAlign: TextAlign.right,
            style: ink.sans(12, 16, ink.muted),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Semantics(
            label: window.label,
            value: value,
            child: RaftProgressBar(
              value: window.usedUp ? 100 : window.percent.toDouble(),
              size: RaftProgressRecipeSize.sm,
              tone: window.usedUp || window.percent >= 80
                  ? RaftProgressRecipeVariant.warning
                  : RaftProgressRecipeVariant.information,
            ),
          ),
        ),
      ],
    );
  }
}

class _UsageInk {
  _UsageInk(this.t);
  final RaftTokens t;
  Color get strong => t.colors['foreground-strong']!;
  Color get muted => t.colors['foreground-muted']!;
  Color get hint => t.colors['foreground-hint']!;
  TextStyle sans(double size, double line, Color color, [FontWeight? w]) =>
      raftCssText.merge(
        RaftTypography.body(
          t,
          size: size,
          line: line,
          color: color,
          weight: w ?? FontWeight.w400,
        ),
      );
}

class RaftRuntimeWarningChip extends StatelessWidget {
  const RaftRuntimeWarningChip({super.key, required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => RaftBadge(
    label: label,
    appearance: RaftBadgeRecipeAppearance.soft,
    variant: RaftBadgeRecipeVariant.warning,
  );
}

class RaftRuntimeUsageChip extends StatefulWidget {
  const RaftRuntimeUsageChip({
    super.key,
    required this.chip,
    required this.label,
    required this.data,
    required this.onOpen,
    required this.onRefresh,
    this.onOpenSheet,
    this.onVisibleChanged,
  });

  final Widget chip;
  final String label;
  final RaftRuntimeUsageData data;
  final VoidCallback onOpen, onRefresh;
  final void Function(BuildContext context)? onOpenSheet;
  final ValueChanged<bool>? onVisibleChanged;

  @override
  State<RaftRuntimeUsageChip> createState() => _RaftRuntimeUsageChipState();
}

class _RaftRuntimeUsageChipState extends State<RaftRuntimeUsageChip> {
  final card = RaftHoverCardController();

  @override
  void dispose() {
    card.dispose();
    super.dispose();
  }

  bool get mobile => RaftInteraction.of(context).touch;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return RaftHoverCard(
      controller: card,
      enabled: !mobile,
      delay: const Duration(milliseconds: 200),
      closeDelay: const Duration(milliseconds: 160),
      align: RaftHoverCardAlign.center,
      sideOffset: 8,
      collisionPadding: 8,
      surface: false,
      width: null,
      closeOnTriggerPress: false,
      onOpenChanged: (open) {
        widget.onVisibleChanged?.call(open);
        if (open) widget.onOpen();
      },
      card: (context) {
        final width = (MediaQuery.sizeOf(context).width - 16).clamp(0, 390);
        final style = RaftCardRecipe.resolve(
          states: t.recipeStates(),
          tokens: t.recipeTokens,
        ).root;
        return Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          label:
              widget.data.dialogLabel ??
              raftFormat(context, '{runtime} runtime account usage', {
                'runtime': widget.data.name,
              }),
          child: RaftRecipeBox(
            key: const ValueKey('runtime-usage-card'),
            style: style,
            tokens: t.recipeTokens,
            width: width.toDouble(),
            padding: EdgeInsets.zero,
            clip: true,
            child: RaftRuntimeUsageSurface(
              data: widget.data,
              onRefresh: widget.onRefresh,
              onClose: card.close,
            ),
          ),
        );
      },
      child: RaftInteractive(
        semanticLabel: widget.label,
        onPressed: () {
          if (mobile && widget.onOpenSheet != null) {
            widget.onOpenSheet!(context);
          } else {
            card.open(pinned: true);
          }
        },
        builder: (context, state) => RaftHoverRegion(
          cursor: SystemMouseCursors.help,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: state.focusVisible
                  ? Border.all(color: t.strong, width: 2)
                  : null,
            ),
            child: widget.chip,
          ),
        ),
      ),
    );
  }
}

class RaftRuntimeUsageStatus extends StatelessWidget {
  const RaftRuntimeUsageStatus({super.key, required this.attention});
  final bool attention;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style = RaftStatusRecipe.resolve(
      size: RaftStatusRecipeSize.sm,
      variant: attention
          ? RaftStatusRecipeVariant.warning
          : RaftStatusRecipeVariant.success,
      states: t.recipeStates(),
      tokens: t.recipeTokens,
    ).root;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Semantics(
        label: raftText(
          context,
          attention ? 'Usage needs attention' : 'Usage healthy',
        ),
        child: RaftRecipeBox(
          key: ValueKey('runtime-usage-health-$attention'),
          style: style,
          tokens: t.recipeTokens,
          width: 8,
          height: 8,
        ),
      ),
    );
  }
}

class RaftRuntimeUsageSheet extends StatelessWidget {
  const RaftRuntimeUsageSheet({
    super.key,
    required this.data,
    required this.onRefresh,
    required this.onClose,
  });
  final RaftRuntimeUsageData data;
  final VoidCallback onRefresh, onClose;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style = RaftCardRecipe.resolve(
      states: t.recipeStates(),
      tokens: t.recipeTokens,
    ).root;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, 12, 12, bottom > 12 ? bottom : 12),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .82,
          ),
          child: RaftRecipeBox(
            key: const ValueKey('runtime-usage-sheet'),
            style: style,
            tokens: t.recipeTokens,
            width: double.infinity,
            padding: EdgeInsets.zero,
            clip: true,
            child: RaftRuntimeUsageSurface(
              data: data,
              onRefresh: onRefresh,
              onClose: onClose,
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showRaftRuntimeUsageSheet(
  BuildContext context, {
  required Listenable listenable,
  required RaftRuntimeUsageData Function(BuildContext context) data,
  required VoidCallback onRefresh,
}) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: raftText(context, 'Close runtime usage'),
  barrierColor: Colors.black.withValues(alpha: .4),
  pageBuilder: (dialogContext, _, _) => Material(
    type: MaterialType.transparency,
    child: ListenableBuilder(
      listenable: listenable,
      builder: (sheetContext, _) => RaftRuntimeUsageSheet(
        data: data(sheetContext),
        onRefresh: onRefresh,
        onClose: () => Navigator.of(dialogContext).pop(),
      ),
    ),
  ),
);

enum _UsageSlot { header, body, footer }

class _PinnedUsageLayout
    extends SlottedMultiChildRenderObjectWidget<_UsageSlot, RenderBox> {
  const _PinnedUsageLayout({
    super.key,
    required this.maxHeight,
    required this.header,
    this.body,
    this.footer,
  });
  final double maxHeight;
  final Widget header;
  final Widget? body, footer;

  @override
  Iterable<_UsageSlot> get slots => _UsageSlot.values;
  @override
  Widget? childForSlot(_UsageSlot slot) => switch (slot) {
    _UsageSlot.header => header,
    _UsageSlot.body => body,
    _UsageSlot.footer => footer,
  };
  @override
  _RenderPinnedUsageLayout createRenderObject(BuildContext context) =>
      _RenderPinnedUsageLayout(maxHeight: maxHeight);
  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPinnedUsageLayout renderObject,
  ) => renderObject.maxHeight = maxHeight;
}

class _RenderPinnedUsageLayout extends RenderBox
    with SlottedContainerRenderObjectMixin<_UsageSlot, RenderBox> {
  _RenderPinnedUsageLayout({required double maxHeight})
    : _maxHeight = maxHeight;
  double _maxHeight;
  set maxHeight(double value) {
    if (_maxHeight == value) return;
    _maxHeight = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! BoxParentData) child.parentData = BoxParentData();
  }

  double _layoutChild(RenderBox? child, BoxConstraints c) {
    if (child == null) return 0;
    child.layout(c, parentUsesSize: true);
    return child.size.height;
  }

  void _pos(RenderBox? child, double y) {
    if (child != null)
      (child.parentData! as BoxParentData).offset = Offset(0, y);
  }

  @override
  void performLayout() {
    final w = constraints.maxWidth;
    final loose = BoxConstraints.tightFor(width: w);
    final header = childForSlot(_UsageSlot.header);
    final body = childForSlot(_UsageSlot.body);
    final footer = childForSlot(_UsageSlot.footer);
    final hh = _layoutChild(header, loose);
    final fh = _layoutChild(footer, loose);
    final rem = _maxHeight - hh - fh;
    final bh = _layoutChild(
      body,
      rem > 0
          ? BoxConstraints(minWidth: w, maxWidth: w, maxHeight: rem)
          : loose,
    );
    _pos(header, 0);
    _pos(body, hh);
    _pos(footer, hh + bh);
    size = constraints.constrain(Size(w, hh + bh + fh));
  }

  @override
  double computeMinIntrinsicWidth(double h) =>
      children.fold(0, (m, c) => math.max(m, c.getMinIntrinsicWidth(h)));
  @override
  double computeMaxIntrinsicWidth(double h) =>
      children.fold(0, (m, c) => math.max(m, c.getMaxIntrinsicWidth(h)));
  @override
  double computeMinIntrinsicHeight(double w) =>
      children.fold(0, (s, c) => s + c.getMinIntrinsicHeight(w));
  @override
  double computeMaxIntrinsicHeight(double w) =>
      children.fold(0, (s, c) => s + c.getMaxIntrinsicHeight(w));

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in children) {
      context.paintChild(
        child,
        offset + (child.parentData! as BoxParentData).offset,
      );
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final child in children.toList().reversed) {
      if (result.addWithPaintOffset(
        offset: (child.parentData! as BoxParentData).offset,
        position: position,
        hitTest: (r, p) => child.hitTest(r, position: p),
      )) {
        return true;
      }
    }
    return false;
  }
}
