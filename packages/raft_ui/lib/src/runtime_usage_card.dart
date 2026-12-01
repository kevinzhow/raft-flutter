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

  RaftButton _button(
    BuildContext context,
    String key,
    String label,
    RaftButtonVariant variant,
    VoidCallback? onPressed, {
    RaftGlyph? glyph,
    bool busy = false,
    bool closeFirst = true,
  }) {
    final text = raftText(context, label);
    return RaftButton(
      key: ValueKey(key),
      label: text,
      glyph: glyph,
      busy: busy,
      loadingLabel: text,
      uiVariant: variant,
      uiSize: RaftButtonSize.md,
      onPressed: closeFirst ? _dialog(onPressed) : onPressed,
    );
  }

  static Widget _section({
    Key? key,
    double vertical = 12,
    Border? border,
    Color? color,
    required Widget child,
  }) => Container(
    key: key,
    padding: EdgeInsets.symmetric(horizontal: 16, vertical: vertical),
    decoration: border != null || color != null
        ? BoxDecoration(color: color, border: border)
        : null,
    child: child,
  );

  static Widget _warningRow(_UsageInk ink, Widget child) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: RaftIcon(RaftGlyph.alertTriangle, size: 16, color: ink.warning),
      ),
      Expanded(child: child),
    ],
  );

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
    final ink = _UsageInk(RaftTokens.of(context));
    final auth = data.auth;
    final showsUsage = data.showsUsage;
    final authOnly = data.provider == null || data.state == 'unsupported';
    final surfaceKey = ValueKey(
      data.provider != null
          ? 'runtime-usage-surface-${data.provider!.toLowerCase()}'
          : 'runtime-auth-surface-${data.runtimeId ?? data.name}',
    );
    final header = _section(
      border: Border(bottom: ink.hairline),
      child: Row(
        spacing: 12,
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
                  style: ink.body(ink.strong, FontWeight.w900),
                ),
                if (auth != null)
                  ?_authHeaderLine(
                    context,
                    ink,
                    auth,
                    showsUsage && data.accounts.isNotEmpty,
                    authOnly,
                  ),
                if (data.version?.trim() case final version?
                    when version.isNotEmpty)
                  Text(
                    version,
                    key: const ValueKey('runtime-usage-version'),
                    style: ink.mono,
                  ),
                Text(
                  raftText(
                    context,
                    'Visible to server admins and the person who connected this Computer',
                  ),
                  style: ink.caption,
                ),
              ],
            ),
          ),
          RaftCloseButton(onPressed: onClose, tooltip: 'Close runtime usage'),
        ],
      ),
    );
    final bodyChildren = <Widget>[
      if (data.readiness case final readiness?)
        _readinessNotice(readiness, ink),
      if (showsUsage)
        _contents(context, ink)
      else if (auth != null)
        _providerRows(context, ink, auth),
    ];
    final Widget? footer = showsUsage
        ? _actions(context, ink)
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

  Widget? _authHeaderLine(
    BuildContext context,
    _UsageInk ink,
    RaftRuntimeAuthData auth,
    bool usageShowsAccount,
    bool authOnly,
  ) {
    Widget badge(Key key, String label, bool success, {bool pixel = false}) =>
        Align(
          alignment: Alignment.centerLeft,
          child: _statusBadge(context, label, success, key: key, pixel: pixel),
        );
    final status = auth.status;
    Widget? content;
    if (auth.perProvider) {
      if (status == 'logged_out') {
        content = Text(
          raftText(context, 'No provider signed in on this Computer'),
          key: const ValueKey('runtime-auth-no-providers'),
          style: ink.body(ink.muted),
        );
      }
    } else if (auth.providerKey) {
      if (status == 'logged_in' || status == 'logged_out') {
        final ok = status == 'logged_in';
        content = badge(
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
    } else if (status == 'logged_out') {
      content = badge(
        const ValueKey('runtime-auth-logged-out'),
        'Signed out',
        false,
      );
    } else if (status == 'logged_in' &&
        !usageShowsAccount &&
        auth.accountText != null) {
      content = Text(
        auth.accountText!,
        key: const ValueKey('runtime-auth-account'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ink.body(ink.strong, FontWeight.w700),
      );
    } else if (authOnly && status == 'logged_in') {
      content = badge(
        const ValueKey('runtime-auth-logged-in'),
        'Signed in',
        true,
      );
    }
    return content == null
        ? null
        : Padding(padding: const EdgeInsets.only(top: 4), child: content);
  }

  Widget _readinessNotice(RaftRuntimeReadinessNotice notice, _UsageInk ink) =>
      _section(
        key: const ValueKey('runtime-readiness-notice'),
        border: Border(bottom: ink.hairline),
        child: _warningRow(
          ink,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                notice.heading,
                style: ink.body(ink.strong, FontWeight.w500),
              ),
              Text(notice.body, style: ink.body(ink.muted)),
              if (notice.linkText case final linkText?)
                RaftTextLink(
                  key: const ValueKey('runtime-readiness-link'),
                  label: linkText,
                  onPressed: notice.onOpenLink,
                ),
            ],
          ),
        ),
      );

  Widget _actions(BuildContext context, _UsageInk ink) {
    final claude = data.claudeLimitReset;
    final authAction = _authAction(context, ink, data.auth);
    return _section(
      key: const ValueKey('runtime-usage-actions'),
      vertical: 10,
      border: Border(top: ink.hairline),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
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
                  _button(
                    context,
                    'runtime-usage-refresh',
                    'Refresh',
                    RaftButtonVariant.outline,
                    data.refreshDisabled || data.refreshing ? null : onRefresh,
                    glyph: data.refreshing ? null : RaftGlyph.refreshCw,
                    busy: data.refreshing,
                    closeFirst: false,
                  ),
                  if (data.limitReset case final limit?)
                    _button(
                      context,
                      'runtime-limit-reset-action',
                      'Use a reset',
                      limit.primary
                          ? RaftButtonVariant.primary
                          : RaftButtonVariant.outline,
                      limit.onUse,
                      glyph: RaftGlyph.timerReset,
                    ),
                  if (claude?.onView case final onView?)
                    _button(
                      context,
                      'claude-limit-resets-view-action',
                      'View available resets',
                      RaftButtonVariant.outline,
                      onView,
                      glyph: RaftGlyph.listChecks,
                    ),
                  if (claude?.onUseFiveHour case final onUseFiveHour?)
                    _button(
                      context,
                      'claude-limit-reset-five-hour-action',
                      'Use 5-hour reset',
                      RaftButtonVariant.primary,
                      onUseFiveHour,
                      glyph: RaftGlyph.timerReset,
                    ),
                ],
              ),
            ],
          ),
          if (claude?.ownerOnly == true)
            Text(
              raftText(
                context,
                'Only the person who connected this Computer can use its Claude resets.',
              ),
              key: const ValueKey('claude-limit-resets-owner-only'),
              style: ink.caption,
            ),
          if (data.statusText case final statusText?)
            Semantics(
              liveRegion: true,
              child: Text(
                statusText,
                key: const ValueKey('runtime-usage-status'),
                style: ink.caption,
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
    final provVariant = auth.outlineAction
        ? RaftButtonVariant.outline
        : RaftButtonVariant.primary;
    return switch (auth.action) {
      RaftRuntimeAuthActionKind.none => null,
      RaftRuntimeAuthActionKind.hint => Text(
        auth.hint ?? '',
        key: const ValueKey('runtime-auth-unavailable'),
        style: ink.caption,
      ),
      RaftRuntimeAuthActionKind.unavailable => Column(
        key: const ValueKey('runtime-auth-cli-unavailable'),
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Text(auth.unavailableText ?? '', style: ink.caption),
          if (auth.installCommand case final installCommand?) ...[
            Text(raftText(context, 'On macOS or Linux:'), style: ink.caption),
            RaftCopyableCode(
              installCommand,
              codeKey: const ValueKey('runtime-auth-install-line'),
            ),
          ],
        ],
      ),
      RaftRuntimeAuthActionKind.addProvider => _button(
        context,
        'runtime-auth-add-provider',
        'Add provider',
        provVariant,
        auth.onSignIn,
        glyph: RaftGlyph.plus,
      ),
      RaftRuntimeAuthActionKind.connectProvider => _button(
        context,
        'runtime-auth-connect-provider',
        'Connect provider',
        provVariant,
        auth.onConnectProvider,
        glyph: RaftGlyph.keyRound,
      ),
      RaftRuntimeAuthActionKind.signOut => _button(
        context,
        'runtime-auth-sign-out',
        'Sign out',
        RaftButtonVariant.ghost,
        auth.onSignOut,
        glyph: RaftGlyph.logOut,
      ),
      RaftRuntimeAuthActionKind.signIn => _button(
        context,
        'runtime-auth-sign-in',
        'Sign in',
        RaftButtonVariant.primary,
        auth.onSignIn,
        glyph: RaftGlyph.logIn,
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
                          style: ink.body(ink.strong, FontWeight.w600),
                        ),
                        Text(p.detail, style: ink.small(ink.muted)),
                      ],
                    ),
                  ),
                  if (p.onSignOut case final onSignOut?)
                    _button(
                      context,
                      'runtime-auth-provider-sign-out-${p.id}',
                      p.isKey ? 'Remove' : 'Sign out',
                      RaftButtonVariant.ghost,
                      onSignOut,
                      glyph: p.isKey ? null : RaftGlyph.logOut,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _contents(BuildContext context, _UsageInk ink) {
    final t = ink.t;
    final divider = ink.hairline;
    if (data.loading && data.state == null) {
      return _section(
        vertical: 20,
        child: Text(
          raftText(context, 'Reading cached snapshot…'),
          style: ink.body(ink.muted),
        ),
      );
    }
    if (data.loadError && data.state == null) {
      return _section(
        vertical: 20,
        child: _warningRow(
          ink,
          Text(
            raftText(context, 'Cached usage could not be read.'),
            style: ink.body(ink.warning),
          ),
        ),
      );
    }
    if (!data.known) {
      return _section(
        vertical: 20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(
              raftText(context, 'No snapshot yet'),
              style: ink.body(ink.strong, FontWeight.w700),
            ),
            Text(
              raftText(
                context,
                'Usage shows here once this Computer reports it. Provider credentials never leave it.',
              ),
              style: ink.small(ink.muted),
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
            _section(
              vertical: 8,
              color: t.colors['warning-soft'],
              border: Border(bottom: divider),
              child: Text(
                raftText(
                  context,
                  'Stale snapshot · every value below is last known',
                ),
                style: ink.sans(11, 16.5, ink.strong, FontWeight.w700),
              ),
            ),
          for (final (i, account) in data.accounts.indexed)
            _section(
              border: i == 0 ? null : Border(top: divider),
              child: _account(context, ink, account),
            ),
          _section(
            vertical: 8,
            border: Border(top: divider),
            child: Text(
              raftFormat(context, 'Updated {updated}', {
                'updated': data.updated ?? raftText(context, 'recently'),
              }),
              style: ink.caption,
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
    final identity = account.identity;
    final resets = account.resetsText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    account.plan ?? raftText(context, 'Runtime account'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ink.body(ink.strong, FontWeight.w700),
                  ),
                  if (identity != null || resets != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          if (identity != null)
                            Flexible(
                              child: Text(
                                identity,
                                key: const ValueKey(
                                  'runtime-account-masked-label',
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ink.mono,
                              ),
                            ),
                          if (identity != null && resets != null)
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
            _statusBadge(context, healthWord, ok, pixel: true),
          ],
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: note.isNotEmpty
                ? Text(raftText(context, note), style: ink.small(ink.muted))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      for (final window in account.windows)
                        _window(context, ink, window),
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
        Text(window.label, style: ink.small(ink.strong, FontWeight.w600)),
        trailing,
      ],
    );
    if (window.status == 'parse_unavailable') {
      return headerRow(
        Text(
          raftText(context, 'Usage unavailable'),
          style: ink.small(ink.warning),
        ),
      );
    }
    final value = switch ((window.usedUp, window.reset)) {
      (true, null) => raftText(context, 'Used up'),
      (true, final reset) => raftFormat(context, 'Used up · back {reset}', {
        'reset': reset,
      }),
      (false, null) => raftFormat(
        context,
        '{percent}% used · reset time unavailable',
        {'percent': window.percent},
      ),
      (false, final reset) => raftFormat(
        context,
        '{percent}% used · resets {reset}',
        {'percent': window.percent, 'reset': reset},
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        headerRow(
          Text(value, textAlign: TextAlign.right, style: ink.small(ink.muted)),
        ),
        Semantics(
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
  Color get warning => t.colors['warning-strong']!;
  BorderSide get hairline => BorderSide(color: t.colors['line-hairline']!);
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
  TextStyle body(Color color, [FontWeight? w]) => sans(14, 20, color, w);
  TextStyle small(Color color, [FontWeight? w]) => sans(12, 16, color, w);
  TextStyle get caption => sans(11, 16.5, hint);
  TextStyle get mono => sans(10, 15, hint).copyWith(fontFamily: t.monoFont);
}

Widget _usageCardBox(
  RaftTokens t, {
  required Key key,
  required double width,
  required RaftRuntimeUsageData data,
  required VoidCallback onRefresh,
  required VoidCallback onClose,
}) => RaftRecipeBox(
  key: key,
  style: RaftCardRecipe.resolve(
    states: t.recipeStates(),
    tokens: t.recipeTokens,
  ).root,
  tokens: t.recipeTokens,
  width: width,
  padding: EdgeInsets.zero,
  clip: true,
  child: RaftRuntimeUsageSurface(
    data: data,
    onRefresh: onRefresh,
    onClose: onClose,
  ),
);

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
        return Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          label:
              widget.data.dialogLabel ??
              raftFormat(context, '{runtime} runtime account usage', {
                'runtime': widget.data.name,
              }),
          child: _usageCardBox(
            t,
            key: const ValueKey('runtime-usage-card'),
            width: width.toDouble(),
            data: widget.data,
            onRefresh: widget.onRefresh,
            onClose: card.close,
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
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, 12, 12, bottom > 12 ? bottom : 12),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .82,
          ),
          child: _usageCardBox(
            t,
            key: const ValueKey('runtime-usage-sheet'),
            width: double.infinity,
            data: data,
            onRefresh: onRefresh,
            onClose: onClose,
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
