// Settings › Theme (Web v1.71.2 components/settings/ServerThemeSection.tsx):
// the device's light/dark mode (saved on this device for every server) and
// the member's own theme for this server (Web theme/serverTheme.ts) with the
// frame's pixel art switch. Choosing applies at once and PATCHes
// /servers/:id/appearance-settings; a failed save puts back the look the
// server last confirmed. A Pro theme on a Free server opens the Web upgrade.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart' show RaftRecord;
import 'package:raft_ui/raft_ui.dart';

import '../data/cause_notice.dart';
import '../data/server_theme_look.dart';
import '../data/workspace_controller.dart';
import '../platform/web_billing.dart' show WebBillingGate;
import 'settings_anchor.dart';
import 'workspace_web_billing.dart' show openWebBillingOrToast;

/// Basics: Raft Yellow (the foundation, the default) and Boring Gray (Pro).
const _basicThemes = ['raft', 'boring'];

/// Avatar series: the ten themed looks' avatars; each theme with frame art.
const _avatarThemes = [
  'bots',
  'critters',
  'space',
  'desk',
  'food',
  'quest',
  'weather',
  'plants',
  'spooky',
];

/// Web `settings.theme.name.*` (`RAFT_THEME_NAME_ID`).
const _themeNames = <String, String>{
  'raft': 'Raft Yellow',
  'boring': 'Boring Gray',
  'bots': 'Bots',
  'critters': 'Critters',
  'space': 'Space',
  'desk': 'Desk',
  'food': 'Food',
  'quest': 'Quest',
  'weather': 'Weather',
  'plants': 'Plants',
  'spooky': 'Spooky',
};

/// A server's stored look as `GET/PATCH /servers/:id/appearance-settings`
/// sends it: `theme` is a theme id or null (Web's stored "no theme" = Raft
/// Yellow; the API names it `raft` on the wire).
typedef _StoredLook = ({String? theme, bool decor});

_StoredLook? _readAppearance(Object? data) {
  if (data is! Map) return null;
  final raw = data['theme'];
  final theme = raw is String && raftThemePackIds.contains(raw)
      ? raw
      : raw == null
      ? null
      : null;
  if (raw != null && theme == null) return null;
  final decor = data['themeDecor'];
  if (decor is! bool) return null;
  return (theme: theme, decor: decor);
}

class ServerThemeSection extends StatefulWidget {
  const ServerThemeSection({
    super.key,
    required this.controller,
    required this.appearance,
    required this.onAppearance,
  });

  final WorkspaceController controller;

  /// The device's appearance (light/dark mode); the theme pack of the server
  /// is the member's own setting below.
  final RaftAppearance appearance;
  final ValueChanged<RaftAppearance> onAppearance;

  @override
  State<ServerThemeSection> createState() => _ServerThemeSectionState();
}

class _ServerThemeSectionState extends State<ServerThemeSection> {
  WorkspaceController get w => widget.controller;

  /// The look the server last confirmed (GET or PATCH answer); a failed save
  /// goes back to it, not to the previous optimistic value.
  _StoredLook? _confirmed;

  /// Only the latest save may confirm or put a look back.
  int _sequence = 0;

  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when the next save starts (Web setError('') in save); the page is remounted per server.
  final _saveFailure = CauseNotice();

  @override
  void initState() {
    super.initState();
    w.addListener(_workspaceChanged);
    unawaited(_loadLook());
  }

  @override
  void dispose() {
    w.removeListener(_workspaceChanged);
    super.dispose();
  }

  /// The server record carries the look; a change (this save, a live
  /// `appearance:updated` patch or a plan change) repaints the cards and the
  /// decorative switch.
  void _workspaceChanged() {
    if (mounted) setState(() {});
  }

  String get _serverId => w.server?.id ?? '';

  /// The stored choice (not the effective look: a stored Pro theme shows as
  /// Raft Yellow on Free, and picking Raft Yellow must still clear it).
  String get _storedChoice {
    final raw = w.server?.json['theme'];
    return raw is String && raftThemePackIds.contains(raw) ? raw : 'raft';
  }

  bool get _freePlan {
    final raw = w.server?.json['plan'];
    return serverPlanIsFree(raw is String ? raw : null);
  }

  /// Reads the look fresh once the page opens (the server list carries it;
  /// this confirms it and applies what the server says).
  Future<void> _loadLook() async {
    final id = _serverId;
    if (id.isEmpty) return;
    try {
      final data = await w.client.get('/servers/$id/appearance-settings');
      if (!mounted || _serverId != id) return;
      final saved = _readAppearance(data);
      if (saved == null) return;
      _confirmed = saved;
      if (_sequence > 0) return;
      _applyPatch({'theme': saved.theme, 'themeDecor': saved.decor});
    } catch (_) {
      // Keep the server record's look.
    }
  }

  /// Patches the server record locally (Web `applyServerPatch`), so the app
  /// theme (app_root's server look) and this page follow at once.
  void _applyPatch(Map<String, dynamic> patch) {
    final server = w.server;
    if (server == null) return;
    final next = RaftRecord({...server.json, ...patch});
    w.server = next;
    w.servers = [
      for (final item in w.servers) item.id == server.id ? next : item,
    ];
    // perf-allow: the page writes the shared server record (its theme is the app look) through the workspace notifier; no feature-owned store exists for it.
    w.notifyListeners();
  }

  Future<void> _save(
    Map<String, dynamic> recordPatch,
    Map<String, dynamic> body,
  ) async {
    final server = w.server;
    if (server == null) return;
    final id = server.id;
    final rawTheme = server.json['theme'];
    final fallback =
        _confirmed ??
        (
          theme: rawTheme is String && raftThemePackIds.contains(rawTheme)
              ? rawTheme
              : null,
          decor: server.json['themeDecor'] != false,
        );
    final sequence = ++_sequence;
    if (_saveFailure.isActive) setState(_saveFailure.clear);
    _applyPatch(recordPatch);
    try {
      final data = await w.client.patch(
        '/servers/$id/appearance-settings',
        data: body,
      );
      final saved = _readAppearance(data);
      if (saved != null) _confirmed = saved;
      if (saved != null && sequence == _sequence && mounted) {
        _applyPatch({'theme': saved.theme, 'themeDecor': saved.decor});
      }
    } catch (_) {
      if (!mounted || sequence != _sequence) return;
      _applyPatch({'theme': fallback.theme, 'themeDecor': fallback.decor});
      setState(
        () => _saveFailure.raise(
          raftText(context, 'Couldn’t save your theme. Try again.'),
        ),
      );
    }
  }

  void _pickTheme(String value) {
    if (!raftThemePackIds.contains(value) || value == _storedChoice) return;
    if (_freePlan && value == 'boring') {
      openWebBillingOrToast(context, w, gate: WebBillingGate.proTheme);
      return;
    }
    unawaited(
      _save({'theme': value == 'raft' ? null : value}, {'theme': value}),
    );
  }

  void _toggleDecor(bool checked) =>
      unawaited(_save({'themeDecor': checked}, {'themeDecor': checked}));

  @override
  Widget build(BuildContext context) {
    final server = w.server;
    if (server == null) return const SizedBox.shrink();
    final look = serverThemeLook(server) ?? ServerThemeLook.raft;
    final hasDecor = raftThemeHasDecor(look.themeId);
    final dark = RaftTokens.of(context).dark;
    // The mode cards preview the look this server paints (the device's mode
    // choice is saved on this device, the pack is the server's theme).
    final modeAppearance = widget.appearance.copyWith(themeId: look.themeId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x6,
      children: [
        if (_saveFailure.message case final message?)
          RaftBanner(
            key: const ValueKey('server-theme-save-failed'),
            description: message,
            status: RaftBannerRecipeStatus.warning,
            size: RaftBannerRecipeSize.sm,
          ),
        RaftSettingsAnchor(
          id: 'theme',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x3,
            children: [
              const RaftSettingsSectionHeader(
                label: 'Light and dark',
                glyph: RaftGlyph.sunMoon,
              ),
              RaftAppearanceModeCards(
                appearance: modeAppearance,
                onChanged: (next) => widget.onAppearance(
                  widget.appearance.copyWith(mode: next.mode),
                ),
              ),
            ],
          ),
        ),
        RaftSettingsAnchor(
          id: 'server-theme',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x6,
            children: [
              _group(
                context,
                label: 'Basics',
                glyph: RaftGlyph.palette,
                description: 'Only you see it.',
                themes: _basicThemes,
                look: look,
                dark: dark,
              ),
              _group(
                context,
                label: 'Avatar series',
                glyph: RaftGlyph.smile,
                themes: _avatarThemes,
                look: look,
                dark: dark,
              ),
              RaftSettingsRowGroup(
                rows: [
                  RaftSettingsRowSpec(
                    title: 'Pixel art on the frame',
                    description: hasDecor
                        ? null
                        : 'This theme has no pixel art.',
                    control: RaftSwitch(
                      key: const ValueKey('server-theme-decor-switch'),
                      value: hasDecor && look.decor,
                      enabled: hasDecor,
                      semanticLabel: raftText(
                        context,
                        'Pixel art on the frame',
                      ),
                      onChanged: hasDecor ? _toggleDecor : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _group(
    BuildContext context, {
    required String label,
    required RaftGlyph glyph,
    String? description,
    required List<String> themes,
    required ServerThemeLook look,
    required bool dark,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: RaftSpace.x3,
    children: [
      RaftSettingsSectionHeader(label: label, glyph: glyph, bottom: 0),
      if (description != null)
        Text(
          raftText(context, description),
          style: RaftTokens.of(
            context,
          ).scale(RaftTypeScale.footnote, color: RaftTokens.of(context).muted),
        ),
      LayoutBuilder(
        builder: (context, constraints) {
          final columns = (constraints.maxWidth / 224).floor().clamp(2, 6);
          final width = (constraints.maxWidth - 12 * (columns - 1)) / columns;
          return Wrap(
            spacing: RaftSpace.x3,
            runSpacing: RaftSpace.x3,
            children: [
              for (final theme in themes)
                SizedBox(
                  width: width,
                  child: _ThemeOptionCard(
                    key: ValueKey('server-theme-$theme'),
                    themeId: theme,
                    label: raftText(context, _themeNames[theme] ?? theme),
                    hint: theme == 'raft' ? raftText(context, 'Default') : null,
                    proBadge: theme == 'boring'
                        ? raftText(context, 'Pro')
                        : null,
                    selected: look.themeId == theme,
                    dark: dark,
                    onTap: () => _pickTheme(theme),
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );
}

/// One theme to choose: a card over a live miniature of the app in that theme
/// (Web `ThemeOptionCard` with `ThemeMiniature`).
class _ThemeOptionCard extends StatelessWidget {
  const _ThemeOptionCard({
    super.key,
    required this.themeId,
    required this.label,
    required this.hint,
    required this.proBadge,
    required this.selected,
    required this.dark,
    required this.onTap,
  });

  final String themeId;
  final String label;
  final String? hint;
  final String? proBadge;
  final bool selected;
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    // ds-allow: Web ThemeOptionCard rounded-container radius token and its 1px/selected border
    final radius = t.size('radius.container', fallback: 10);
    final borderWidth = selected ? 1.5 : 1.0;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(
            RaftSpace.x2 + RaftSpace.hairline - borderWidth,
          ),
          decoration: BoxDecoration(
            color: t.card,
            // ds-allow: Web ThemeOptionCard rounded-container radius
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: selected
                  ? t.colors['line-strong']!
                  : t.colors['line-hairline']!,
              width: borderWidth,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x2,
            children: [
              _ThemeMiniature(themeId: themeId, dark: dark),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: RaftSpace.x1),
                child: Row(
                  spacing: RaftSpace.x1_5,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.scale(
                          RaftTypeScale.callout,
                          weight: FontWeight.w600,
                          color: t.colors['foreground'] ?? t.ui.foreground,
                        ),
                      ),
                    ),
                    if (hint case final hint?)
                      Text(
                        hint,
                        style: t.scale(
                          RaftTypeScale.caption,
                          color: t.colors['foreground-hint'] ?? t.muted,
                        ),
                      ),
                    if (proBadge case final pro?)
                      RaftBadge(
                        label: pro,
                        variant: RaftBadgeRecipeVariant.information,
                      ),
                    if (selected) ...[
                      const Spacer(),
                      RaftIcon(
                        RaftGlyph.check,
                        size: 16,
                        color: t.colors['foreground'],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The app in miniature wearing the theme (Web `ThemeMiniature`): frame bar,
/// rail strip, sidebar with a brand pill and the paper's lines, painted from
/// that pack's own tokens in the current brightness.
class _ThemeMiniature extends StatelessWidget {
  const _ThemeMiniature({required this.themeId, required this.dark});

  final String themeId;
  final bool dark;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 16 / 10,
    child: CustomPaint(painter: _ThemeMiniaturePainter(themeId, dark)),
  );
}

class _ThemeMiniaturePainter extends CustomPainter {
  _ThemeMiniaturePainter(this.themeId, this.dark);

  final String themeId;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final tokens = RaftTokens.theme(pack: packForThemeId(themeId), dark: dark);
    final c = tokens.colors;
    final seam = tokens.ui.lineSeam;
    final ink = c['foreground'] ?? tokens.ui.foreground;
    final stickerInk = c['sticker-ink'] ?? ink;
    final radius = tokens.size('radius.control', fallback: 8);
    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final frame = Paint()..color = c['layer-frame'] ?? seam;
    final line = Paint()
      ..color = seam
      ..strokeWidth = RaftSpace.hairline;
    canvas
      ..save()
      ..clipRRect(outer)
      ..drawRect(Offset.zero & size, frame);
    // The frame's top bar and left rail strip.
    canvas
      ..drawLine(Offset(0, 12), Offset(size.width, 12), line)
      ..drawLine(const Offset(12, 12), Offset(12, size.height), line);
    final bodyWidth = size.width - 12;
    final sidebarWidth = bodyWidth / 3;
    // The sidebar: a surface with a brand pill and two text lines.
    canvas
      ..drawRect(
        Rect.fromLTWH(12, 12, sidebarWidth, size.height - 12),
        Paint()..color = c['layer-sidebar'] ?? frame.color,
      )
      ..drawLine(
        Offset(12 + sidebarWidth, 12),
        Offset(12 + sidebarWidth, size.height),
        line,
      );
    final contentLeft = 12 + sidebarWidth;
    final contentWidth = size.width - contentLeft;
    canvas.drawRect(
      Rect.fromLTWH(contentLeft, 12, contentWidth, size.height - 12),
      Paint()..color = c['layer-canvas'] ?? frame.color,
    );
    void bar(
      double x,
      double y,
      double width,
      double height,
      Color color,
      double r,
    ) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, width, height),
          Radius.circular(r),
        ),
        Paint()..color = color,
      );
    }

    bar(18, 18, (sidebarWidth - 12) * 0.75, 4, ink.withValues(alpha: 0.3), 2);
    final pill = RRect.fromRectAndRadius(
      Rect.fromLTWH(18, 26, (sidebarWidth - 12) * 0.9, 10),
      // ds-allow: Web ThemeMiniature's brand pill (rounded 3px)
      const Radius.circular(3),
    );
    canvas
      ..drawRRect(pill, Paint()..color = c['brand'] ?? ink)
      ..drawRRect(
        pill,
        Paint()
          ..color = stickerInk
          ..style = PaintingStyle.stroke
          ..strokeWidth = RaftSpace.hairline,
      );
    bar(18, 40, (sidebarWidth - 12) * 0.67, 4, ink.withValues(alpha: 0.15), 2);
    final left = contentLeft + 8;
    final lineWidth = (contentWidth - 16).clamp(0.0, double.infinity);
    bar(left, 20, lineWidth * 0.5, 5, ink.withValues(alpha: 0.4), 2);
    bar(left, 31, lineWidth * 0.75, 5, ink.withValues(alpha: 0.15), 2);
    bar(left, 42, lineWidth * 0.67, 5, ink.withValues(alpha: 0.15), 2);
    canvas
      ..drawRRect(
        outer,
        Paint()
          ..color = seam
          ..style = PaintingStyle.stroke
          ..strokeWidth = RaftSpace.hairline,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_ThemeMiniaturePainter old) =>
      old.themeId != themeId || old.dark != dark;
}
