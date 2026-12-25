// Web v1.71.2 a connection's page (features/settings/im-bridges/
// ImBridgeConnectionPage.tsx, v3 design §2: a settings sub-page, "IM bridges ›
// <account>"). Its sections are fixed and a provider fills them: the head,
// the provider's own connection section (the Slack wizard or the Feishu
// card: setup steps, status, credentials, deliveries, disconnect), Feishu's
// "Read all messages in associated group chat" statement (once per
// connection), and What syncs (the API's capabilities plus the web's three
// rows).

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/feishu_bridge_provisioning.dart';
import '../data/im_bridge_providers.dart';
import '../data/im_bridge_surface_gate.dart';
import '../data/im_bridges.dart';
import '../data/workspace_controller.dart';
import 'feishu_bridge_card.dart';
import 'im_bridges_section.dart';
import 'im_bridges_view.dart';

String _providerName(String id) => imBridgeProviderDefinition(id)?.name ?? id;

/// The overview's summary is of this connection: the same registration and
/// epoch, or neither connected.
bool _sameConnection(
  FeishuBridgeConnectionRef? shown,
  ImBridgeConnectionSummary? read,
) {
  if (shown == null || read == null) return shown == null && read == null;
  return read.registrationId == shown.registrationId &&
      read.connectionEpoch == shown.connectionEpoch;
}

class ImBridgesConnectionPage extends StatefulWidget {
  const ImBridgesConnectionPage({
    super.key,
    required this.controller,
    required this.provider,
  });

  final WorkspaceController controller;
  final String provider;

  @override
  State<ImBridgesConnectionPage> createState() =>
      _ImBridgesConnectionPageState();
}

class _ImBridgesConnectionPageState extends State<ImBridgesConnectionPage> {
  ImBridgesSurfaceGate? _gate;
  ImBridgesOverview? _overview;
  bool _loading = true, _refreshing = false, _stale = false, _failed = false;
  int _attempt = 0, _read = 0;

  /// The connection the provider's own section shows: set up, reconnected or
  /// replaced there, this page reads again and the statement starts over.
  ({String key, FeishuBridgeConnectionRef? connection})? _shown;

  /// Drawn afresh to read the connection again: a statement refused because
  /// the connection changed.
  int _sectionRead = 0;
  bool _statementChanged = false;
  String? _rejected;

  @override
  void initState() {
    super.initState();
    unawaited(_readGate());
  }

  Future<void> _readGate() async {
    final attempt = ++_attempt;
    final w = widget.controller;
    try {
      final gate = await evaluateImBridgesSurfaceGate(
        w.client,
        serverId: w.server?.id,
        role: w.server?.string('role'),
      );
      if (mounted && attempt == _attempt) setState(() => _gate = gate);
      if (gate.enabled) await _reload();
    } catch (_) {
      if (mounted && attempt == _attempt) {
        setState(
          () => _gate = (resolved: true, enabled: false, providers: const []),
        );
      }
    }
  }

  Future<bool> _reload() async {
    final mine = ++_read;
    if (mounted) setState(() => _refreshing = true);
    try {
      final next = await ImBridgesApi(widget.controller.client).overview();
      if (!mounted || mine != _read) return false;
      setState(() {
        _overview = next;
        _loading = false;
        _refreshing = false;
        _stale = false;
        _failed = false;
      });
      return true;
    } catch (_) {
      if (!mounted || mine != _read) return false;
      setState(() {
        _loading = false;
        _refreshing = false;
        _failed = _overview == null;
        _stale = _overview != null;
      });
      return false;
    }
  }

  void _onShownChange(String key, FeishuBridgeConnectionRef? connection) {
    if (mounted) {
      setState(() => _shown = (key: key, connection: connection));
    }
    unawaited(_reload());
  }

  /// A statement Confirm was refused because the connection changed: the card
  /// reads again, and consent starts over for the connection it then shows.
  void _connectionChanged() {
    setState(() {
      _statementChanged = true;
      _rejected = _shown?.key;
      _sectionRead += 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final gate = _gate;
    if (gate == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: RaftSpace.x6),
        child: Center(child: RaftSpinner()),
      );
    }
    if (!gate.providers.contains(widget.provider)) {
      // Only a provider that is on gets a connection page; an address for one
      // that is off shows the overview (SettingsPanel `imBridgeConnection`).
      return ImBridgesSettingsSection(controller: widget.controller);
    }
    final w = widget.controller;
    final providerName = raftText(context, _providerName(widget.provider));
    final entry = _overview?.provider(widget.provider);
    final shown = _shown;
    // Feishu's name, statement and health are shown only from a read of the
    // very connection the card shows: another one's, read before or after,
    // never is.
    final matched =
        widget.provider != 'feishu' ||
        (shown != null && _sameConnection(shown.connection, entry?.connection));
    final connection = matched ? entry?.connection : null;
    // Couldn't check: the read failed or couldn't read Feishu (HTTP 200 with
    // `error`), or, read since, it is about another connection than the
    // card's.
    final unchecked =
        widget.provider == 'feishu' &&
        !_loading &&
        !_refreshing &&
        shown != null &&
        (_stale || _failed || entry?.error != null || !matched);
    final disagree =
        !_stale && !_loading && !_failed && entry?.error == null && !matched;
    void checkAgain() {
      if (disagree) {
        setState(() => _sectionRead += 1);
      } else {
        unawaited(_reload());
      }
    }

    return Column(
      key: ValueKey('im-bridge-connection-page-${widget.provider}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x6,
      children: [
        RaftListRowGroup(
          children: [
            RaftListRow(
              variant: RaftListRowVariant.plain,
              interactive: false,
              children: [
                const RaftIconTile(glyph: RaftGlyph.arrowLeftRight),
                Expanded(
                  child: RaftListRowBody(
                    children: [
                      RaftListRowTitle(
                        connection?.accountName ?? providerName,
                        localize: false,
                      ),
                      RaftListRowSubtitle(providerName, localize: false),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        KeyedSubtree(
          key: ValueKey('im-bridge-section-$_sectionRead'),
          child: widget.provider == 'slack'
              ? IMBridgesView(controller: w, embedded: true)
              : FeishuBridgeCard(
                  key: ValueKey(
                    'feishu-bridge-card-${w.server?.id ?? 'none'}-$_sectionRead',
                  ),
                  controller: w,
                  canManage: entry?.canManage == true,
                  healthReason: connection?.healthReason,
                  onShownChange: _onShownChange,
                  channels: [
                    for (final channel in w.channels)
                      if ((channel.type == 'channel' ||
                              channel.type == 'private') &&
                          !channel.archived)
                        (id: channel.id, name: channel.name),
                  ],
                ),
        ),
        if (unchecked)
          RaftBanner(
            key: const ValueKey('im-bridge-connection-unchecked'),
            status: RaftBannerRecipeStatus.warning,
            size: RaftBannerRecipeSize.sm,
            glyph: RaftGlyph.alertTriangle,
            description: raftFormat(
              context,
              "Couldn't check the latest state of the {provider} connection.",
              {'provider': providerName},
            ),
            actions: [
              RaftButton(
                onPressed: checkAgain,
                label: raftText(context, 'Try again'),
              ),
            ],
          ),
        if (widget.provider == 'feishu' && entry != null && connection != null)
          _FeishuGroupMsgStatementSection(
            key: ValueKey(shown?.key ?? 'none'),
            controller: w,
            entry: entry,
            shownConnection: shown != null && shown.key != _rejected
                ? shown.connection
                : null,
            changed: _statementChanged,
            onConfirming: () => setState(() => _statementChanged = false),
            onConnectionChanged: _connectionChanged,
            onStated: _reload,
          ),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: RaftSpace.x5),
            child: Center(child: RaftSpinner()),
          ),
        if (entry != null) _WhatSyncs(entry: entry),
      ],
    );
  }
}

/// Feishu's "Read all messages in associated group chat"
/// (`im:message.group_msg`) statement, made once per connection by an owner
/// or admin: no Feishu API shows the approval, so a person states it.
/// Linking a channel from its settings enables with it; without one the
/// server refuses the link (`feishu_group_msg_statement_required`, which
/// opens this page).
class _FeishuGroupMsgStatementSection extends StatefulWidget {
  const _FeishuGroupMsgStatementSection({
    super.key,
    required this.controller,
    required this.entry,
    required this.shownConnection,
    required this.changed,
    required this.onConfirming,
    required this.onConnectionChanged,
    required this.onStated,
  });

  final WorkspaceController controller;
  final ImBridgeProviderEntry entry;

  /// The connection the Feishu card above shows: the statement is made for it
  /// and no other.
  final FeishuBridgeConnectionRef? shownConnection;

  /// The last Confirm was refused because the connection changed.
  final bool changed;
  final VoidCallback onConfirming;
  final VoidCallback onConnectionChanged;

  /// Reads the page again (a failed read is the page's to say).
  final Future<bool> Function() onStated;

  @override
  State<_FeishuGroupMsgStatementSection> createState() =>
      _FeishuGroupMsgStatementSectionState();
}

class _FeishuGroupMsgStatementSectionState
    extends State<_FeishuGroupMsgStatementSection> {
  bool _approved = false, _busy = false, _failed = false;

  /// A Confirm the server took: shown at once, so the form never offers itself
  /// again, even if the read after it fails.
  ImBridgeGroupMsgStatement? _stated;

  String _statementLine(BuildContext context, ImBridgeGroupMsgStatement s) {
    final member = widget.controller.entityDirectory.member(s.byUserId);
    final who = member == null
        ? raftText(context, 'a former member')
        : ((member['displayName'] as String?)?.isNotEmpty ?? false)
        ? member['displayName'] as String
        : (member['name'] as String?) ?? raftText(context, 'a former member');
    final at = DateTime.tryParse(s.at)?.toLocal();
    final date = at == null
        ? s.at
        : DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag())
              .format(at);
    return raftFormat(context, 'Confirmed by {who} on {date}', {
      'who': who,
      'date': date,
    });
  }

  Future<void> _confirm() async {
    final target = widget.shownConnection;
    if (target == null) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    widget.onConfirming();
    try {
      final statement = await ImBridgesApi(widget.controller.client)
          .stateFeishuGroupMsgApproval(
            registrationId: target.registrationId,
            connectionEpoch: target.connectionEpoch,
          );
      if (mounted) setState(() => _stated = statement);
      await widget.onStated();
    } catch (cause) {
      if (!mounted) return;
      if (imBridgeRefusalCode(cause) == 'feishu_state_changed') {
        setState(() => _approved = false);
        widget.onConnectionChanged();
      } else {
        setState(() => _failed = true);
      }
      await widget.onStated();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final statement = widget.entry.connection?.groupMsgStatement ?? _stated;
    final muted = t.scale(RaftTypeScale.callout, color: t.muted);
    final body = t.scale(RaftTypeScale.callout, color: t.strong);
    final consequence = Text(
      raftText(
        context,
        statement != null
            ? 'Without it, only messages that @ the bot come into Raft.'
            : 'Without it, only messages that @ the bot come into Raft. Your name and the time you confirm show on this connection.',
      ),
      key: const ValueKey('im-bridge-feishu-statement-consequence'),
      style: muted,
    );
    return RaftCard(
      key: const ValueKey('im-bridge-feishu-statement'),
      padding: const EdgeInsets.all(RaftSpace.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RaftSpace.x4,
        children: [
          Text(
            raftText(
              context,
              '“Read all messages in associated group chat” permission',
            ),
            key: const ValueKey('im-bridge-feishu-statement-title'),
            style: t.scale(RaftTypeScale.headline, color: t.strong),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x3,
            children: [
              if (statement != null) ...[
                Text(
                  _statementLine(context, statement),
                  key: const ValueKey('im-bridge-feishu-statement-made'),
                  style: body,
                ),
                consequence,
              ] else if (widget.entry.canManage) ...[
                Text(
                  raftText(
                    context,
                    "Give the app Feishu's “Read all messages in associated group chat” permission (im:message.group_msg), then confirm here. Once covers your whole organization.",
                  ),
                  style: body,
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: RaftSpace.x1,
                  children: [
                    for (final (i, id) in const [
                      'In the Feishu developer console, add the permission to the app and publish a new version.',
                      "Ask your Feishu admin to approve the version in Feishu Admin → Workplace → App review. If the app's creator is the admin, it takes effect when published.",
                    ].indexed)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${i + 1}.', style: body),
                          const SizedBox(width: RaftSpace.x2),
                          Expanded(
                            child: Text(raftText(context, id), style: body),
                          ),
                        ],
                      ),
                  ],
                ),
                consequence,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RaftCheckbox(
                      key: const ValueKey(
                        'im-bridge-feishu-statement-approved',
                      ),
                      value: _approved,
                      onChanged: _busy
                          ? null
                          : (checked) => setState(() => _approved = checked),
                      semanticLabel: raftText(
                        context,
                        'My Feishu admin approved “Read all messages in associated group chat”',
                      ),
                    ),
                    const SizedBox(width: RaftSpace.x2),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _busy
                            ? null
                            : () => setState(() => _approved = !_approved),
                        child: Text(
                          raftText(
                            context,
                            'My Feishu admin approved “Read all messages in associated group chat”',
                          ),
                          style: t.scale(
                            RaftTypeScale.callout,
                            weight: FontWeight.w600,
                            color: t.strong,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: RaftButton(
                    key: const ValueKey('im-bridge-feishu-statement-confirm'),
                    label: raftText(context, 'Confirm'),
                    loadingLabel: raftText(context, 'Confirming…'),
                    busy: _busy,
                    uiVariant: RaftButtonVariant.accent,
                    uiSize: RaftButtonSize.md,
                    onPressed:
                        !_approved || widget.shownConnection == null || _busy
                        ? null
                        : () => unawaited(_confirm()),
                  ),
                ),
              ] else ...[
                Text(raftText(context, 'Not confirmed yet.'), style: body),
                consequence,
              ],
              if (_failed || widget.changed)
                RaftBanner(
                  key: const ValueKey('im-bridge-feishu-statement-error'),
                  status: RaftBannerRecipeStatus.warning,
                  size: RaftBannerRecipeSize.sm,
                  glyph: RaftGlyph.alertTriangle,
                  description: raftText(
                    context,
                    widget.changed
                        ? "The Feishu connection changed. Here's how it is now; confirm again if you still need to."
                        : "That didn't go through. Try again in a moment.",
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// What syncs, both directions (v3 §2.1): ✓ syncs, "Doesn't sync", "—" for a
/// direction that doesn't apply.
class _WhatSyncs extends StatelessWidget {
  const _WhatSyncs({required this.entry});

  final ImBridgeProviderEntry entry;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final definition = imBridgeProviderDefinition(entry.id);
    if (definition == null) return const SizedBox.shrink();
    final caps = entry.capabilities;
    ImBridgeDirectionFact toIm(String key) => switch (key) {
      'threads' => caps.threads.toIm,
      'mentions' => caps.mentions.toIm,
      'files' => caps.files.toIm,
      'reactions' => caps.reactions.toIm,
      'edits' => caps.edits.toIm,
      'deletes' => caps.deletes.toIm,
      _ => null,
    };
    ImBridgeDirectionFact fromIm(String key) => switch (key) {
      'threads' => caps.threads.fromIm,
      'mentions' => caps.mentions.fromIm,
      'files' => caps.files.fromIm,
      'reactions' => caps.reactions.fromIm,
      'edits' => caps.edits.fromIm,
      'deletes' => caps.deletes.fromIm,
      _ => null,
    };
    final rows = imBridgeCapabilityRows(
      definition,
      apiToIm: toIm,
      apiFromIm: fromIm,
    );
    final providerName = raftText(context, definition.name);
    final header = t.scale(
      RaftTypeScale.footnote,
      weight: FontWeight.w600,
      color: t.muted,
    );
    final cell = t.scale(RaftTypeScale.callout, color: t.strong);

    Widget direction(ImBridgeDirectionFact fact, String key) {
      if (fact == null) {
        return Semantics(
          label: raftText(context, "Doesn't apply in this direction"),
          child: Text('—', style: cell),
        );
      }
      if (fact) {
        return Row(
          spacing: RaftSpace.x1,
          children: [
            RaftIcon(RaftGlyph.check, size: 16, color: t.strong),
            Text(raftText(context, 'Syncs'), style: cell),
          ],
        );
      }
      return Text(raftText(context, "Doesn't sync"), style: cell);
    }

    return Column(
      key: const ValueKey('im-bridge-what-syncs'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x3,
      children: [
        RaftSettingsSectionHeader(
          label: raftText(context, 'What syncs'),
          bottom: 0,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: RaftSpace.x2),
              child: Row(
                children: [
                  const Expanded(flex: 3, child: SizedBox.shrink()),
                  Expanded(
                    flex: 2,
                    child: Text(
                      raftFormat(context, 'Raft → {provider}', {
                        'provider': providerName,
                      }),
                      style: header,
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      raftFormat(context, '{provider} → Raft', {
                        'provider': providerName,
                      }),
                      style: header,
                    ),
                  ),
                ],
              ),
            ),
            for (final row in rows) ...[
              const RaftSeparator(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: RaftSpace.x2),
                child: Row(
                  key: ValueKey('im-bridge-syncs-${row.key.name}'),
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        raftText(
                          context,
                          imBridgeCapabilityRowLabels[row.key] ?? '',
                        ),
                        style: cell,
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: direction(row.toIm, '${row.key.name}-to'),
                    ),
                    Expanded(
                      flex: 2,
                      child: direction(row.fromIm, '${row.key.name}-from'),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        Text(
          raftText(context, "—: doesn't apply in this direction"),
          style: t.scale(RaftTypeScale.caption, color: t.muted),
        ),
      ],
    );
  }
}
