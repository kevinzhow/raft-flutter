import 'card.dart' show RaftCard;

import 'package:flutter/material.dart';

import 'raft_underline.dart';
import 'system_inset.dart';
import 'banner.dart';
import 'components.dart' show RaftButton;
import 'design_primitives.dart' show RaftSpinner, RaftTypography;
import 'feedback_inbox.dart' show RaftDashedBorderPainter;
import 'error_presentation.dart';
import 'icons.dart';
import 'list_items.dart' show RaftSectionEyebrow;
import 'settings_controls.dart' show RaftSettingsRecipeButton;
import 'localization.dart';
import 'recipes/button_variants.g.dart'
    show RaftButtonRecipeSize, RaftButtonRecipeVariant;
import 'settings_layout.dart';
import 'raft/switch.dart';
import 'raft/ui_tokens.dart';
import 'indicators.dart' show RaftSkeleton;
import 'theme.dart';
import 'tokens/tokens.dart' show RaftTypeScale;
import 'tooltip.dart' show RaftTooltip;

Widget _errorBanner(String message) =>
    RaftErrorBanner(message, small: true, bold: true);

TextStyle _body12(
  RaftTokens t, {
  FontWeight weight = FontWeight.w400,
  Color? color,
}) => RaftTypography.body(t, size: 12, line: 16, weight: weight, color: color);

@immutable
class RaftServerLab {
  const RaftServerLab({
    required this.key,
    required this.name,
    required this.description,
    required this.checked,
    required this.editable,
    this.disabledReason = '',
    this.onChanged,
  });
  final String key, name, description, disabledReason;
  final bool checked, editable;
  final ValueChanged<bool>? onChanged;
}

enum RaftServerLabsStatus { loading, unavailable, ready, failed }

class RaftServerLabsSection extends StatelessWidget {
  const RaftServerLabsSection({
    super.key,
    required this.status,
    this.masterEnabled = false,
    this.canSetMaster = false,
    this.onMasterChanged,
    this.labs = const [],
    this.error,
    this.busy = false,
  });
  final RaftServerLabsStatus status;
  final bool masterEnabled, canSetMaster, busy;
  final ValueChanged<bool>? onMasterChanged;
  final List<RaftServerLab> labs;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final text = RaftSettingsText(t);
    final divider = Colors.black.withValues(alpha: .1);
    final masterLine = t.colors['line-muted']!;
    final note = RaftTypography.mono(t, size: 12, line: 16, color: t.muted);
    final description = RaftTypography.body(
      t,
      size: 12,
      line: 20,
      color: text.muted,
    );
    final body = switch (status) {
      RaftServerLabsStatus.loading => const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          RaftSkeleton(fromRecipe: true, width: double.infinity, height: 40),
          RaftSkeleton(fromRecipe: true, width: double.infinity, height: 64),
          RaftSkeleton(fromRecipe: true, width: double.infinity, height: 64),
        ],
      ),
      RaftServerLabsStatus.unavailable => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: RaftIcon(RaftGlyph.alertTriangle, size: 16, color: t.muted),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  raftText(context, 'Labs settings unavailable'),
                  style: text.title,
                ),
                Text(
                  raftText(
                    context,
                    'This server does not expose the authoritative Labs settings API yet.',
                  ),
                  style: description,
                ),
              ],
            ),
          ),
        ],
      ),
      RaftServerLabsStatus.failed => _errorBanner(
        error ?? raftText(context, 'Failed to load Labs settings.'),
      ),
      RaftServerLabsStatus.ready => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: masterLine, width: 2)),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 32),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                spacing: 16,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(
                          raftText(context, 'Server labs access'),
                          style: text.title,
                        ),
                        if (!canSetMaster)
                          Text(
                            raftText(
                              context,
                              'Only server owners can change the master gate.',
                            ),
                            style: note,
                          ),
                      ],
                    ),
                  ),
                  RaftSwitch(
                    key: const ValueKey('server-labs-master'),
                    value: masterEnabled,
                    size: RaftSwitchSize.md,
                    enabled: canSetMaster && !busy,
                    semanticLabel: raftText(context, 'Server labs access'),
                    onChanged: onMasterChanged,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (labs.isEmpty)
            Text(
              raftText(context, 'No Labs available for this server'),
              style: description.copyWith(
                height: 16 / 12,
                color: t.colors['foreground-hint'],
              ),
            )
          else
            for (final (i, lab) in labs.indexed)
              Container(
                key: ValueKey('server-lab-${lab.key}'),
                padding: EdgeInsets.only(
                  top: i == 0 ? 0 : 12,
                  bottom: i == labs.length - 1 ? 0 : 12,
                ),
                decoration: i == 0
                    ? null
                    : BoxDecoration(
                        border: Border(
                          top: BorderSide(color: divider, width: 2),
                        ),
                      ),
                child: Opacity(
                  opacity: lab.editable ? 1 : .6,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    spacing: 16,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [
                            Text(
                              lab.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.title,
                            ),
                            Text(lab.description, style: description),
                            if (lab.disabledReason.isNotEmpty)
                              Text(
                                raftText(context, lab.disabledReason),
                                style: note,
                              ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 44,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: RaftTooltip(
                            message: raftText(context, lab.disabledReason),
                            enabled: lab.disabledReason.isNotEmpty,
                            child: RaftSwitch(
                              value: lab.checked,
                              size: RaftSwitchSize.md,
                              enabled: lab.editable && !busy,
                              semanticLabel: '${lab.name} enrollment',
                              onChanged: lab.onChanged,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          if (error case final error?) ...[
            const SizedBox(height: 16),
            _errorBanner(error),
          ],
        ],
      ),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RaftSettingsSectionHeader(
            label: 'Labs',
            glyph: RaftGlyph.flaskConical,
            count: status == RaftServerLabsStatus.ready ? labs.length : null,
          ),
          RaftSettingsCard(child: body),
        ],
      ),
    );
  }
}

class RaftProviderConnectionsFrame extends StatelessWidget {
  const RaftProviderConnectionsFrame({
    super.key,
    required this.rows,
    this.loading = false,
    this.error,
    this.onAdd,
    this.canAdd = true,
  });
  final List<Widget> rows;
  final bool loading, canAdd;
  final String? error;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final text = RaftSettingsText(t);
    final muted = t.muted;
    final edge = t.colors['line-muted']!;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 768),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            RaftSettingsSectionHeader(
              label: 'Provider connections',
              glyph: RaftGlyph.keyRound,
              bottom: 0,
              action: onAdd == null
                  ? null
                  : RaftButton(
                      key: const ValueKey('provider-connections-add'),
                      label: 'Add provider connection',
                      glyph: RaftGlyph.plus,
                      tone: RaftButtonRecipeVariant.default_,
                      size: RaftButtonRecipeSize.sm,
                      onPressed: canAdd ? onAdd : null,
                    ),
            ),
            Text(
              raftText(
                context,
                'Store a provider credential once, then reuse the connection when creating or editing Agents. Credentials are encrypted and never shown again.',
              ),
              style: text.bodyMuted.copyWith(color: muted),
            ),
            if (error case final error?)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  border: Border.all(color: edge, width: 2),
                ),
                child: Text(
                  raftText(context, error),
                  style: RaftTypography.body(
                    t,
                    size: 14,
                    line: 20,
                    weight: FontWeight.w500,
                    color: const Color(0xFF9F0712),
                  ),
                ),
              ),
            if (loading)
              const SizedBox(height: 128, child: Center(child: RaftSpinner()))
            else if (rows.isEmpty)
              CustomPaint(
                foregroundPainter: RaftDashedBorderPainter(edge, 2),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 42,
                  ),
                  child: Text(
                    raftText(context, 'No provider connections yet'),
                    textAlign: TextAlign.center,
                    style: text.bodyMuted.copyWith(color: muted),
                  ),
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: t.panel,
                  border: Border.all(color: edge, width: 2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, row) in rows.indexed) ...[
                      if (i > 0) Container(height: 2, color: edge),
                      row,
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class RaftMessagingBridgesSection extends StatelessWidget {
  const RaftMessagingBridgesSection({
    super.key,
    this.child,
    this.failed = false,
  });
  final Widget? child;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x4,
      children: [
        Column(
          key: const ValueKey('im-bridges-header'),
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: RaftSpace.x1,
          children: [
            RaftSectionEyebrow(raftText(context, 'Messaging')),
            Semantics(
              header: true,
              child: Text(
                raftText(context, 'Messaging bridges'),
                style: t.scale(RaftTypeScale.headline, color: t.ink),
              ),
            ),
          ],
        ),
        if (failed)
          const RaftBanner(
            status: RaftBannerRecipeStatus.warning,
            size: RaftBannerRecipeSize.lg,
            glyph: RaftGlyph.alertTriangle,
            title: 'Raft for Slack',
            description: 'The Slack bridge operation failed. No setup state was assumed.',
          )
        else
          ?child,
      ],
    );
  }
}

@immutable
class RaftMcpAction {
  const RaftMcpAction({
    required this.glyph,
    required this.tooltip,
    this.variant = RaftButtonRecipeVariant.default_,
    this.onPressed,
  });
  final RaftGlyph glyph;
  final String tooltip;
  final RaftButtonRecipeVariant variant;
  final VoidCallback? onPressed;
}

@immutable
class RaftMcpTool {
  const RaftMcpTool(this.label, [this.description]);
  final String label;
  final String? description;
}

@immutable
class RaftMcpServerRow {
  const RaftMcpServerRow({
    required this.id,
    required this.name,
    required this.provider,
    required this.endpointUrl,
    this.enabled = true,
    this.authMode = 'none',
    this.oauthStatus,
    this.hasCredentials = false,
    this.description,
    this.lastCheckError,
    this.tools = const [],
    this.actions = const [],
    this.usageCalls,
    this.usageLastUsed,
    this.usageLastTool,
  });

  final String? usageCalls, usageLastUsed, usageLastTool;
  final String id, name, provider, endpointUrl, authMode;
  final bool enabled, hasCredentials;
  final String? oauthStatus, description, lastCheckError;
  final List<RaftMcpTool> tools;
  final List<RaftMcpAction> actions;
}

@immutable
class RaftMcpRecommendation {
  const RaftMcpRecommendation({
    required this.id,
    required this.name,
    required this.description,
    this.added = false,
    this.onAdd,
  });
  final String id, name, description;
  final bool added;
  final VoidCallback? onAdd;
}

class RaftMcpServersSection extends StatefulWidget {
  const RaftMcpServersSection({
    super.key,
    required this.servers,
    this.recommendations = const [],
    this.loading = false,
    this.scrollable = false,
    this.error,
    this.onAddServer,
    this.usage = false,
  });

  final bool usage, loading, scrollable;
  final List<RaftMcpServerRow> servers;
  final List<RaftMcpRecommendation> recommendations;
  final String? error;
  final VoidCallback? onAddServer;

  @override
  State<RaftMcpServersSection> createState() => _RaftMcpServersSectionState();
}

class _RaftMcpServersSectionState extends State<RaftMcpServersSection> {
  final expanded = <String>{};

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final text = RaftSettingsText(t);
    final description = _body12(t, color: text.muted);
    WidgetBuilder item(double top, Widget Function() build) =>
        (_) => top == 0
        ? build()
        : Padding(
            padding: EdgeInsets.only(top: top),
            child: build(),
          );
    Widget header(String label, int count, {Widget? action, String? detail}) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            RaftSettingsSectionHeader(
              label: label,
              count: count,
              bottom: 0,
              action: action,
            ),
            if (detail != null)
              Text(raftText(context, detail), style: description),
          ],
        );
    Widget addButton({bool primary = false}) => RaftButton(
      key: ValueKey(primary ? 'mcp-empty-add' : 'mcp-add-server'),
      label: 'Add MCP server',
      glyph: RaftGlyph.plus,
      tone: primary
          ? RaftButtonRecipeVariant.default_
          : RaftButtonRecipeVariant.outline,
      size: primary ? RaftButtonRecipeSize.md : RaftButtonRecipeSize.sm,
      onPressed: widget.onAddServer,
    );
    final items = <WidgetBuilder>[
      if (widget.error case final error?) (_) => _errorBanner(error),
      item(
        widget.error == null ? 0 : 24,
        () => header(
          widget.usage ? 'MCP usage' : 'MCP servers',
          widget.servers.length,
          action: widget.usage
              ? (widget.loading
                    ? Text(
                        raftText(context, 'Loading usage…'),
                        style: _body12(
                          t,
                          weight: FontWeight.w700,
                          color: t.muted,
                        ),
                      )
                    : null)
              : widget.onAddServer == null
              ? null
              : addButton(),
          detail: widget.usage
              ? 'MCP servers this agent has used. Enabled server tools are available automatically.'
              : 'Configure the MCP catalog, credentials, and provider connections for this Raft Server.',
        ),
      ),
      if (widget.loading)
        item(
          12,
          () => Text(
            raftText(context, 'Loading MCP servers…'),
            style: RaftTypography.mono(
              t,
              size: 12,
              line: 16,
              color: t.colors['foreground-placeholder'],
            ),
          ),
        )
      else if (widget.servers.isEmpty)
        item(
          12,
          () => _buildMcpEmptyState(
            context,
            t,
            text,
            usage: widget.usage,
            action: widget.onAddServer == null || widget.usage
                ? null
                : addButton(primary: true),
          ),
        )
      else
        for (final server in widget.servers)
          item(
            12,
            () => _buildMcpServerCard(
              context,
              t,
              text,
              server,
              toolsOpen: expanded.contains(server.id),
              onToggleTools: () => setState(() {
                if (!expanded.remove(server.id)) expanded.add(server.id);
              }),
            ),
          ),
      if (widget.recommendations.isNotEmpty) ...[
        item(
          24,
          () => header(
            'Recommended',
            widget.recommendations.length,
            detail: 'Common MCP servers with connection details prefilled.',
          ),
        ),
        for (final r in widget.recommendations)
          item(
            12,
            () => RaftCard.item(
              key: ValueKey('mcp-recommendation-${r.id}'),
              interactive: false,
              child: Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(r.name, style: text.title),
                        Text(r.description, style: text.bodyMuted),
                      ],
                    ),
                  ),
                  RaftButton(
                    label: r.added ? 'Added' : 'Add',
                    glyph: r.added ? RaftGlyph.check : RaftGlyph.plus,
                    tone: RaftButtonRecipeVariant.outline,
                    size: RaftButtonRecipeSize.sm,
                    onPressed: r.added ? null : r.onAdd,
                  ),
                ],
              ),
            ),
          ),
      ],
    ];
    if (widget.scrollable) {
      return ListView.builder(
        primary: false,
        padding: raftScrollPadding(
          context,
          RaftSettingsPanelFrame.contentInset,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) => items[index](context),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final build in items) build(context)],
    );
  }
}

Widget _buildMcpServerCard(
  BuildContext context,
  RaftTokens t,
  RaftSettingsText text,
  RaftMcpServerRow server, {
  required bool toolsOpen,
  required VoidCallback onToggleTools,
}) {
  final line = t.colors['line-muted']!;
  Widget badge(String label, Color fill, {Color? color}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: fill,
      border: Border.all(color: line),
    ),
    child: Text(
      label,
      style: RaftTypography.body(
        t,
        size: 10,
        line: 15,
        weight: FontWeight.w700,
        color: color ?? text.strong,
      ),
    ),
  );
  final oauth = server.oauthStatus ?? 'disconnected';
  final (oauthFill, oauthInk) = switch (oauth) {
    'connected' => (t.colors['success-soft']!, t.colors['success-strong']!),
    'error' => (t.colors['danger-soft']!, t.colors['danger-strong']!),
    _ => (t.colors['accent-soft']!, t.colors['accent-strong']!),
  };
  final muted = RaftTypography.body(t, size: 14, line: 20, color: t.muted);
  final placeholder = t.colors['foreground-placeholder']!;
  return RaftCard.item(
    key: ValueKey('mcp-server-${server.id}'),
    interactive: false,
    child: Column(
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
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(server.name, style: text.title),
                      if (!server.enabled)
                        badge(
                          raftText(context, 'Disabled'),
                          t.colors['fill-muted']!,
                        ),
                      badge(server.provider, text.panel),
                      if (server.authMode == 'oauth')
                        badge('OAuth $oauth', oauthFill, color: oauthInk)
                      else if (server.hasCredentials)
                        badge(
                          raftText(context, 'Credentials stored'),
                          t.colors['accent-soft']!,
                          color: t.colors['accent-strong'],
                        ),
                    ],
                  ),
                  if (server.description case final desc?
                      when desc.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(desc, style: muted),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    server.endpointUrl,
                    style: RaftTypography.mono(
                      t,
                      size: 12,
                      line: 16,
                      color: placeholder,
                    ),
                  ),
                  if (server.usageCalls != null) ...[
                    const SizedBox(height: 12),
                    _buildMcpUsageGrid(context, t, server),
                  ],
                  if (server.lastCheckError case final checkError?) ...[
                    const SizedBox(height: 12),
                    _errorBanner(checkError),
                  ],
                ],
              ),
            ),
            if (server.actions.isNotEmpty)
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  for (final action in server.actions)
                    RaftTooltip(
                      message: raftText(context, action.tooltip),
                      child: Semantics(
                        label: raftText(context, action.tooltip),
                        child: RaftSettingsRecipeButton(
                          label: '',
                          glyph: action.glyph,
                          glyphSize: 14,
                          variant: action.variant,
                          size: RaftButtonRecipeSize.iconSm,
                          onPressed: action.onPressed,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: GestureDetector(
            key: ValueKey('mcp-tools-toggle-${server.id}'),
            behavior: HitTestBehavior.opaque,
            onTap: onToggleTools,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                RaftIcon(
                  toolsOpen ? RaftGlyph.chevronUp : RaftGlyph.chevronDown,
                  size: 13,
                  color: text.muted,
                ),
                RaftUnderlinedText(
                  '${server.tools.length} ${server.tools.length == 1 ? 'tool' : 'tools'}',
                  style: _body12(t, weight: FontWeight.w700, color: t.muted),
                ),
              ],
            ),
          ),
        ),
        if (toolsOpen) ...[
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(maxHeight: 320),
            decoration: BoxDecoration(
              color: t.colors['fill-muted']!.withValues(alpha: .4),
              border: Border.symmetric(horizontal: BorderSide(color: line)),
            ),
            child: server.tools.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    child: Text(
                      raftText(context, 'Test this server to discover tools.'),
                      style: text.description,
                    ),
                  )
                : SingleChildScrollView(
                    child: Wrap(
                      children: [
                        for (final tool in server.tools)
                          FractionallySizedBox(
                            widthFactor: .5,
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 64),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                border: Border(bottom: BorderSide(color: line)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 2,
                                children: [
                                  Text(
                                    tool.label,
                                    style: RaftTypography.body(
                                      t,
                                      size: 14,
                                      line: 20,
                                      weight: FontWeight.w700,
                                      color: text.strong,
                                    ),
                                  ),
                                  if (tool.description case final desc?)
                                    Text(
                                      desc,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.description,
                                    ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ],
    ),
  );
}

Widget _buildMcpUsageGrid(
  BuildContext context,
  RaftTokens t,
  RaftMcpServerRow server,
) {
  final strong = _body12(t, weight: FontWeight.w700, color: t.strong);
  final value = _body12(t, color: t.muted);
  final wide = MediaQuery.sizeOf(context).width >= 640;
  Widget cell(String label, String text, {bool mono = false}) {
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(raftText(context, label), style: strong),
        Text(
          text,
          style: mono
              ? RaftTypography.mono(t, size: 12, line: 16, color: value.color)
              : value,
        ),
      ],
    );
    return wide ? Expanded(child: column) : column;
  }

  return Flex(
    direction: wide ? Axis.horizontal : Axis.vertical,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      cell('Calls', server.usageCalls ?? ''),
      cell('Last used', server.usageLastUsed ?? ''),
      cell('Last tool', server.usageLastTool ?? '', mono: true),
    ],
  );
}

Widget _buildMcpEmptyState(
  BuildContext context,
  RaftTokens t,
  RaftSettingsText text, {
  Widget? action,
  bool usage = false,
}) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
  child: Column(
    children: [
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: t.dark ? t.colors['layer-inset'] : t.colors['fill-muted'],
          borderRadius: BorderRadius.circular(6),
        ),
        child: RaftIcon(
          RaftGlyph.blocks,
          size: 18,
          color: t.colors['foreground-placeholder'],
        ),
      ),
      const SizedBox(height: 8),
      Text(
        raftText(
          context,
          usage ? 'No MCP usage yet' : 'No managed MCP servers yet',
        ),
        textAlign: TextAlign.center,
        style: RaftTypography.heading(
          t,
          size: 14,
          line: 20,
          weight: FontWeight.w500,
        ).copyWith(color: t.dark ? t.muted : t.colors['foreground']),
      ),
      const SizedBox(height: 8),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 260),
        child: Text(
          raftText(
            context,
            usage
                ? 'Enabled MCP servers are available automatically and appear here after this agent calls one.'
                : 'Add a Streamable HTTP server or start from a recommended integration.',
          ),
          textAlign: TextAlign.center,
          style: text.bodyMuted.copyWith(height: 1.625),
        ),
      ),
      if (action != null) ...[const SizedBox(height: 20), action],
    ],
  ),
);
