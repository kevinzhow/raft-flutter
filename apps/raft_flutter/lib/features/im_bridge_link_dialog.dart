// Web v1.71.2 one channel's IM bridge dialog (features/settings/im-bridges/
// ImBridgeLinkDialog.tsx + ImBridgeConversationPicker.tsx): connect (choose the
// IM, then its channel or group, then Connect) or change (the same, with Save
// and an Actions section: pause or resume where the provider can pause one
// link, and disconnect). Everything goes through the channel endpoints; what
// the row then shows follows the answer's link status. A 409
// im_bridge_link_changed reads the channel again first, then says so, and
// redoes nothing.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/im_bridge_copy.dart';
import '../data/im_bridge_link_display.dart';
import '../data/im_bridge_providers.dart';
import '../data/im_bridges.dart';
import '../data/workspace_controller.dart';
import 'settings_sub_pages.dart';

class ImBridgeLinkDialog extends StatefulWidget {
  const ImBridgeLinkDialog({
    super.key,
    required this.controller,
    required this.channelId,
    required this.channelLabel,
    required this.onClose,
    required this.onChanged,
    this.onOpenConnection,
    this.channelField,
  });

  final WorkspaceController controller;

  /// The channel whose IM bridge this dialog changes. Null until one is
  /// chosen in [channelField] (Settings' "Connect a channel"): the dialog
  /// then shows only the channel field, and the caller swaps in a dialog for
  /// the chosen channel.
  final String? channelId;

  /// "#design", for the title and the sentences.
  final String channelLabel;
  final VoidCallback onClose;

  /// Something was stored or refused as changed: the caller reads again. The
  /// link answer comes along so the row keeps what is still missing.
  final void Function(ImBridgeChannelLinkResponse? answer) onChanged;

  /// Leaves for the provider's connection page; default opens its settings
  /// sub-page.
  final void Function(String provider, {String? section})? onOpenConnection;

  /// The Raft channel picker (`ImBridgeChannelField`), above the dialog's
  /// own choices. The caller redraws the dialog for the channel it answers.
  final Widget? channelField;

  @override
  State<ImBridgeLinkDialog> createState() => _ImBridgeLinkDialogState();
}

class _ImBridgeLinkDialogState extends State<ImBridgeLinkDialog> {
  ImBridgesApi get _api => ImBridgesApi(widget.controller.client);

  ImBridgeChannelState? _channel;
  bool _loading = false, _failed = false, _stale = false;
  bool _convLoading = false, _convFailed = false, _convAttention = false;
  List<ImBridgeConversation> _conversations = const [];

  String? _providerChoice, _conversationChoice, _conversationLabel;
  // ignore: raft_lints/avoid_imperative_notice_state -- One notice code (changed/failed/taken/unavailable/connectionChanged) cleared on the next action; no sentence is stored.
  String? _notice;
  String? _confirmFor, _refusedLabel, _refusedFor;
  ({ImBridgeLink link, String? waitingReason})? _saved;
  String? _busy;
  int _listVersion = 0, _started = 0, _convStarted = 0;
  bool _alive = true;

  @override
  void initState() {
    super.initState();
    if (widget.channelId != null) {
      _loading = true;
      unawaited(_loadChannel());
    }
  }

  @override
  void dispose() {
    _alive = false;
    super.dispose();
  }

  List<ImBridgeChannelProvider> get _offered {
    final providers = _channel?.providers ?? const <ImBridgeChannelProvider>[];
    return [
      for (final p in providers)
        if (p.usable ||
            p.unusableReason == 'needs_attention' ||
            p.unusableReason == 'unavailable')
          p,
    ];
  }

  ImBridgeChannelProvider? get _provider {
    final link = _channel?.link;
    final offered = _offered;
    final chosen = _providerChoice ?? link?.provider;
    return offered.where((p) => p.id == chosen).firstOrNull ??
        offered.where((p) => p.usable).firstOrNull ??
        offered.firstOrNull;
  }

  String? get _conversationId {
    final provider = _provider, link = _channel?.link;
    if (_conversationChoice != null) return _conversationChoice;
    if (link != null && provider?.id == link.provider) return link.remoteId;
    return null;
  }

  Future<ImBridgeChannelState?> _readChannel({bool fresh = false}) async {
    final channelId = widget.channelId;
    if (channelId == null) return null;
    final mine = ++_started;
    try {
      final next = await _api.channelState(channelId);
      if (!mounted || mine != _started) return next;
      setState(() {
        _channel = next;
        _loading = false;
        _failed = false;
        _stale = false;
      });
      return next;
    } catch (_) {
      if (mounted && mine == _started) {
        setState(() {
          _loading = false;
          _failed = _channel == null;
          _stale = _channel != null;
        });
      }
      return null;
    }
  }

  Future<void> _loadChannel() async {
    final state = await _readChannel();
    if (state != null && mounted) await _loadConversations();
  }

  Future<void> _loadConversations() async {
    final provider = _provider;
    final channel = _channel;
    final channelId = widget.channelId;
    if (provider == null || channel == null || channelId == null) return;
    final mine = ++_convStarted;
    final canRead = provider.usable;
    if (!canRead) {
      setState(() {
        _convLoading = false;
        _convFailed = false;
        _convAttention = false;
        _conversations = const [];
      });
      return;
    }
    setState(() {
      _convLoading = true;
      _convFailed = false;
      _convAttention = false;
    });
    try {
      final answer = await _api.conversations(channelId, provider.id);
      if (!mounted || mine != _convStarted) return;
      setState(() {
        _conversations = answer.conversations;
        _convLoading = false;
      });
    } catch (cause) {
      if (!mounted || mine != _convStarted) return;
      setState(() {
        _convLoading = false;
        _convAttention = isImBridgeConnectionRefusal(cause);
        _convFailed = !_convAttention;
      });
    }
  }

  void _openConnection(String provider, {String? section}) {
    final custom = widget.onOpenConnection;
    if (custom != null) {
      custom(provider, section: section);
      return;
    }
    final page = imBridgeConnectionSubPage(provider, section: section);
    if (page == null) {
      widget.onClose();
      return;
    }
    widget.onClose();
    if (mounted) openSettingsSubPage(context, page);
  }

  void _toastLinked(ImBridgeLink link) {
    showRaftToast(
      context,
      imBridgeLinkedToast(
        context,
        widget.channelLabel,
        link.provider,
        link.remoteName,
      ),
    );
  }

  void _chooseProvider(String next) {
    setState(() {
      _providerChoice = next;
      _conversationChoice = null;
      _conversationLabel = null;
      _refusedFor = null;
      if (_notice == 'taken' || _notice == 'unavailable') _notice = null;
      _refusedLabel = null;
    });
    unawaited(_loadConversations());
  }

  void _chooseConversation(String id, String label) {
    setState(() {
      _conversationChoice = id;
      _conversationLabel = label;
      if (_notice == 'taken' || _notice == 'unavailable') _notice = null;
      _refusedLabel = null;
    });
  }

  void _forgetChoices() {
    setState(() {
      _providerChoice = null;
      _conversationChoice = null;
      _conversationLabel = null;
      _refusedFor = null;
    });
  }

  Future<void> _changedElsewhere() async {
    setState(() => _saved = null);
    _forgetChoices();
    widget.onChanged(null);
    await _readChannel(fresh: true);
    if (mounted) setState(() => _notice = 'changed');
  }

  Future<bool> _settle(
    ({String provider, String conversationId}) request,
    ImBridgeLink? seen,
  ) async {
    final fresh = await _readChannel(fresh: true);
    widget.onChanged(null);
    if (fresh == null || !mounted) return false;
    final found = fresh.link;
    if (found == null) {
      if (seen != null) {
        setState(() => _saved = null);
        setState(() => _notice = 'changed');
        _forgetChoices();
      }
      return false;
    }
    if (seen != null &&
        found.bindingId == seen.bindingId &&
        found.bindingEpoch == seen.bindingEpoch) {
      return false;
    }
    if (found.provider != request.provider ||
        found.remoteId != request.conversationId) {
      setState(() {
        _saved = null;
        _notice = 'changed';
      });
      _forgetChoices();
      return false;
    }
    setState(() => _notice = null);
    if (found.status == 'syncing') {
      _toastLinked(found);
      if (_alive) widget.onClose();
    } else if (found.status == 'pending') {
      setState(() => _saved = (link: found, waitingReason: found.reason));
    }
    return true;
  }

  Future<void> _save(
    ({String provider, String conversationId}) request, {
    ImBridgeLink? seen,
    String? label,
    bool settleOnFailure = true,
  }) async {
    final channelId = widget.channelId;
    if (channelId == null) return;
    setState(() {
      _busy = 'save';
      _notice = null;
      _refusedFor = null;
    });
    try {
      final answer = await _api.link(
        channelId,
        provider: request.provider,
        conversationId: request.conversationId,
        replaces: seen == null
            ? null
            : (bindingId: seen.bindingId, bindingEpoch: seen.bindingEpoch),
      );
      widget.onChanged(answer);
      if (!mounted) return;
      final stored = answer.link;
      if (stored?.status == 'syncing') {
        if (answer.outcome != 'unchanged') _toastLinked(stored!);
        if (_alive) widget.onClose();
        return;
      }
      if (answer.waitingReason == 'link_changed') {
        await _changedElsewhere();
        return;
      }
      if (answer.outcome == 'unchanged' ||
          stored == null ||
          stored.status != 'pending' ||
          imBridgeWaitingDisplay(answer.waitingReason).group == 5) {
        if (_alive) widget.onClose();
        return;
      }
      setState(
        () => _saved = (link: stored, waitingReason: answer.waitingReason),
      );
    } catch (cause) {
      if (!mounted) return;
      final refusal = imBridgeConversationRefusal(cause);
      if (refusal != null) {
        setState(() {
          _saved = null;
          _conversationChoice = null;
          _conversationLabel = null;
        });
        widget.onChanged(null);
        await _readChannel(fresh: true);
        if (!mounted) return;
        setState(() {
          _listVersion += 1;
          _refusedLabel = label ?? request.conversationId;
          _notice = refusal;
        });
        await _loadConversations();
      } else if (isImBridgeConnectionChanged(cause)) {
        setState(() => _saved = null);
        widget.onChanged(null);
        await _readChannel(fresh: true);
        if (mounted) {
          setState(() {
            _confirmFor = request.provider;
            _notice = 'connectionChanged';
          });
        }
      } else if (isImBridgeLinkChanged(cause)) {
        await _changedElsewhere();
      } else if (isImBridgeConnectionRefusal(cause)) {
        setState(() {
          _saved = null;
          _refusedFor = request.provider;
        });
      } else {
        setState(() => _notice = 'failed');
        if (settleOnFailure) await _settle(request, seen);
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _change(String kind, ImBridgeLink seen) async {
    final channelId = widget.channelId;
    if (channelId == null) return;
    setState(() {
      _busy = kind;
      _notice = null;
    });
    final ref = (bindingId: seen.bindingId, bindingEpoch: seen.bindingEpoch);
    try {
      final api = _api;
      switch (kind) {
        case 'pause':
          await api.pause(channelId, ref);
        case 'resume':
          await api.resume(channelId, ref);
        default:
          await api.unlink(channelId, ref);
      }
      widget.onChanged(null);
      if (kind == 'disconnect') {
        if (_alive) widget.onClose();
        return;
      }
      setState(() => _saved = null);
      await _readChannel(fresh: true);
    } catch (cause) {
      if (!mounted) return;
      if (isImBridgeLinkChanged(cause)) {
        await _changedElsewhere();
      } else {
        setState(() => _notice = 'failed');
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _submit() async {
    final provider = _provider, conversationId = _conversationId;
    if (provider == null || conversationId == null) return;
    if (widget.channelId == null) return;
    final request = (provider: provider.id, conversationId: conversationId);
    final label = _conversationLabel ?? conversationId;
    final link = _channel?.link;
    if (link == null) {
      await _save(request, label: label);
      return;
    }
    final old = imBridgeConversationLabel(
      link.provider,
      link.remoteName,
      raftText(context, 'the channel'),
    );
    final confirmed = await showRaftDialog<bool>(
      context: context,
      builder: (_) => RaftConfirmDialog(
        title: raftFormat(context, 'Disconnect “{old}” and connect “{new}”?', {
          'old': old,
          'new': label,
        }),
        message: raftFormat(
          context,
          '{channel} stops syncing with “{old}”. Messages already synced stay.',
          {'channel': widget.channelLabel, 'old': old},
        ),
        confirmLabel: raftText(context, 'Disconnect and connect'),
        loadingLabel: raftText(context, 'Connecting…'),
        confirmVariant: RaftButtonRecipeVariant.warning,
        onConfirm: () async {},
      ),
    );
    if (confirmed == true && mounted) {
      await _save(request, seen: link, label: label);
    }
  }

  Future<void> _askDisconnect(ImBridgeLink link) async {
    final remote = imBridgeConversationLabel(
      link.provider,
      link.remoteName,
      raftText(context, 'the channel'),
    );
    final confirmed = await showRaftDialog<bool>(
      context: context,
      builder: (_) => RaftConfirmDialog(
        title: raftFormat(context, 'Disconnect {channel} from {remote}?', {
          'channel': widget.channelLabel,
          'remote': remote,
        }),
        message: raftText(
          context,
          'The two stop syncing; messages already synced stay.',
        ),
        confirmLabel: raftText(context, 'Disconnect'),
        loadingLabel: raftText(context, 'Disconnecting…'),
        confirmVariant: RaftButtonRecipeVariant.warning,
        onConfirm: () async {},
      ),
    );
    if (confirmed == true && mounted) await _change('disconnect', link);
  }

  void _savedStep(ImBridgeLinkAction action, ImBridgeLink target) {
    switch (action) {
      case ImBridgeLinkAction.openConnection:
        _openConnection(target.provider);
      case ImBridgeLinkAction.change:
        setState(() => _saved = null);
      case ImBridgeLinkAction.disconnect:
        unawaited(_askDisconnect(target));
      case ImBridgeLinkAction.enable:
      case ImBridgeLinkAction.retry:
        unawaited(
          _save(
            (provider: target.provider, conversationId: target.remoteId),
            label: imBridgeConversationLabel(
              target.provider,
              target.remoteName,
              target.remoteId,
            ),
          ),
        );
      case ImBridgeLinkAction.resume:
        break;
    }
  }

  void _confirmAccess() =>
      _openConnection(_confirmFor ?? 'feishu', section: 'groupMsgStatement');

  Future<void> _readAgain() async {
    await _readChannel(fresh: true);
    if (mounted) await _loadConversations();
  }

  @override
  Widget build(BuildContext context) {
    final channel = _channel;
    final link = channel?.link;
    final readOnly = channel != null && !channel.canManage;
    final offered = _offered;
    final sole = offered.length == 1 ? offered.first : null;
    final provider = _provider;
    final providerName = raftText(
      context,
      imBridgeProviderDefinition(provider?.id ?? '')?.name ?? '',
    );
    final noun = raftText(
      context,
      imBridgeProviderDefinition(provider?.id ?? '')?.conversationNoun ??
          'channel or group',
    );
    final title = link != null
        ? sole != null
              ? raftFormat(context, 'Change the {noun} for {channel}', {
                  'noun': sole.id == 'slack'
                      ? raftText(context, 'Slack channel')
                      : raftText(context, 'Feishu group'),
                  'channel': widget.channelLabel,
                })
              : raftFormat(context, 'Change the IM bridge of {channel}', {
                  'channel': widget.channelLabel,
                })
        : sole != null
        ? raftFormat(context, 'Connect {channel} to {provider}', {
            'channel': widget.channelLabel,
            'provider': raftText(
              context,
              imBridgeProviderDefinition(sole.id)?.name ?? '',
            ),
          })
        : raftFormat(context, 'Connect {channel} to an IM', {
            'channel': widget.channelLabel,
          });
    final lead = sole != null
        ? raftFormat(
            context,
            'Messages here appear in the {noun} you choose, and theirs appear here.',
            {
              'noun': provider?.id == 'slack'
                  ? raftText(context, 'Slack channel')
                  : raftText(context, 'Feishu group'),
            },
          )
        : raftText(
            context,
            'Messages here appear in the channel or group you choose, and theirs appear here.',
          );
    final t = RaftTokens.of(context);
    final held = _stale || readOnly;
    final unchanged =
        link != null &&
        provider != null &&
        link.provider == provider.id &&
        link.remoteId == _conversationId;
    final canSubmit =
        !held &&
        widget.channelId != null &&
        provider != null &&
        provider.usable &&
        _refusedFor != provider.id &&
        _conversationId != null &&
        !unchanged &&
        _saved == null;
    final linkProvider = link == null
        ? null
        : channel?.providers.where((p) => p.id == link.provider).firstOrNull;
    final pausable =
        linkProvider?.capabilities.pausable == true &&
        (link?.status == 'syncing' || link?.status == 'paused');
    final pending = _saved == null && link?.status == 'pending'
        ? (link: link!, waitingReason: link.reason)
        : null;

    Widget? body;
    if (widget.channelId == null) {
      // No channel chosen yet (Settings' "Connect a channel"): only the
      // channel field above says what to do.
      body = null;
    } else if (_loading) {
      // ds-allow: a loading spinner centred in the dialog body's placeholder height
      body = const SizedBox(height: 160, child: Center(child: RaftSpinner()));
    } else if (_failed) {
      body = RaftBanner(
        key: const ValueKey('im-bridge-dialog-load-failed'),
        status: RaftBannerRecipeStatus.warning,
        description: raftText(
          context,
          "Couldn't load this channel's IM bridge.",
        ),
        actions: [
          RaftButton(
            label: raftText(context, 'Try again'),
            uiVariant: RaftButtonVariant.outline,
            onPressed: () => unawaited(_readAgain()),
          ),
        ],
      );
    } else if (readOnly) {
      body = Text(
        raftText(context, 'Only a server owner or admin can change these.'),
        key: const ValueKey('im-bridge-dialog-read-only'),
        style: t.scale(RaftTypeScale.footnote, color: t.muted),
      );
    } else if (_saved case final saved?) {
      body = _SavedBanner(
        channelLabel: widget.channelLabel,
        link: saved.link,
        waitingReason: saved.waitingReason,
        busy: _busy != null,
        disabled: held,
        onStep: _savedStep,
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RaftSpace.x4,
        children: [
          if (pending != null)
            _SavedBanner(
              channelLabel: widget.channelLabel,
              link: pending.link,
              waitingReason: pending.waitingReason,
              busy: _busy != null,
              disabled: held,
              onStep: _savedStep,
            ),
          if (offered.length > 1)
            RaftSelectField<String>(
              key: const ValueKey('im-bridge-dialog-provider'),
              label: raftText(context, 'IM'),
              value: provider?.id,
              items: [
                for (final entry in offered)
                  RaftSelectItem(
                    value: entry.id,
                    label: _providerItemLabel(context, entry),
                  ),
              ],
              onChanged: _busy != null || held
                  ? null
                  : (value) {
                      if (value != null) _chooseProvider(value);
                    },
            ),
          if (provider != null)
            _conversationArea(context, provider, providerName, noun),
        ],
      );
    }

    Widget? noticeBanner() {
      if (_stale && _channel != null) {
        return RaftBanner(
          key: const ValueKey('im-bridge-dialog-notice-unread'),
          status: RaftBannerRecipeStatus.warning,
          size: RaftBannerRecipeSize.sm,
          description: raftText(
            context,
            _notice == 'changed'
                ? "Someone just changed this channel's link, but the current link couldn't be loaded."
                : "Couldn't load the latest state of IM bridges.",
          ),
          actions: [
            RaftButton(
              label: raftText(context, 'Try again'),
              uiVariant: RaftButtonVariant.outline,
              uiSize: RaftButtonSize.sm,
              onPressed: () => unawaited(_readAgain()),
            ),
          ],
        );
      }
      if (_notice == 'connectionChanged' && provider?.id == _confirmFor) {
        return RaftBanner(
          key: const ValueKey('im-bridge-dialog-notice-connection-changed'),
          status: RaftBannerRecipeStatus.warning,
          size: RaftBannerRecipeSize.sm,
          description: raftText(
            context,
            'The Feishu connection was just updated. Confirm its access again before changing the link.',
          ),
          actions: [
            RaftButton(
              key: const ValueKey('im-bridge-dialog-confirm-access'),
              label: raftText(context, 'Confirm access'),
              uiVariant: RaftButtonVariant.outline,
              uiSize: RaftButtonSize.sm,
              onPressed: _confirmAccess,
            ),
          ],
        );
      }
      if (_notice == 'taken' || _notice == 'unavailable') {
        return RaftBanner(
          key: ValueKey('im-bridge-dialog-notice-$_notice'),
          status: RaftBannerRecipeStatus.warning,
          size: RaftBannerRecipeSize.sm,
          description: _notice == 'taken'
              ? raftFormat(
                  context,
                  '“{name}” is already connected to another channel. Choose another one.',
                  {'name': _refusedLabel ?? ''},
                )
              : raftFormat(
                  context,
                  "This {noun} can't be connected. Choose another one.",
                  {'noun': noun.isEmpty ? raftText(context, 'group') : noun},
                ),
        );
      }
      if (_notice != null && _notice != 'connectionChanged') {
        return RaftBanner(
          key: ValueKey('im-bridge-dialog-notice-$_notice'),
          status: _notice == 'changed'
              ? RaftBannerRecipeStatus.info
              : RaftBannerRecipeStatus.warning,
          size: RaftBannerRecipeSize.sm,
          description: raftText(
            context,
            _notice == 'changed'
                ? "Someone just changed this channel's link. Check the current link, then decide whether to change it."
                : "That didn't go through. Try again in a moment.",
          ),
        );
      }
      return null;
    }

    final banner = noticeBanner();
    final footer = _saved != null || readOnly
        ? RaftButtonWrap(
            children: [
              RaftButton(
                key: const ValueKey('im-bridge-dialog-close'),
                label: raftText(context, 'Close'),
                uiVariant: RaftButtonVariant.outline,
                onPressed: widget.onClose,
              ),
            ],
          )
        : RaftButtonWrap(
            children: [
              RaftButton(
                key: const ValueKey('im-bridge-dialog-cancel'),
                label: raftText(context, 'Cancel'),
                uiVariant: RaftButtonVariant.ghost,
                onPressed: _busy == 'save' ? null : widget.onClose,
              ),
              RaftButton(
                key: const ValueKey('im-bridge-dialog-submit'),
                label: raftText(context, link != null ? 'Save' : 'Connect'),
                loadingLabel: raftText(context, 'Connecting…'),
                busy: _busy == 'save',
                uiVariant: RaftButtonVariant.accent,
                onPressed: !canSubmit || (_busy != null && _busy != 'save')
                    ? null
                    : _submit,
              ),
            ],
          );

    return RaftDialog.card(
      title: title,
      onClose: widget.onClose,
      closeEnabled: _busy != 'save',
      contentKey: const ValueKey('im-bridge-link-dialog'),
      footer: footer,
      child: Padding(
        padding: const EdgeInsets.all(RaftSpace.x4),
        child: RaftGapColumn(
          gap: RaftSpace.x3,
          children: [
            Text(lead, style: t.scale(RaftTypeScale.footnote, color: t.muted)),
            ?banner,
            ?widget.channelField,
            ?body,
            if (link != null &&
                _saved == null &&
                !readOnly &&
                _channel != null) ...[
              RaftSettingsSectionHeader(
                label: raftText(context, 'Actions'),
                bottom: 0,
              ),
              RaftButtonWrap(
                children: [
                  if (pausable)
                    RaftButton(
                      key: const ValueKey('im-bridge-dialog-pause-resume'),
                      label: raftText(
                        context,
                        link.status == 'paused' ? 'Resume sync' : 'Pause sync',
                      ),
                      uiVariant: RaftButtonVariant.outline,
                      busy: _busy == 'pause' || _busy == 'resume',
                      onPressed: _busy != null || held
                          ? null
                          : () => unawaited(
                              _change(
                                link.status == 'paused' ? 'resume' : 'pause',
                                link,
                              ),
                            ),
                    ),
                  RaftButton(
                    key: const ValueKey('im-bridge-dialog-disconnect'),
                    label: raftText(context, 'Disconnect'),
                    uiVariant: RaftButtonVariant.outline,
                    onPressed: _busy != null || held
                        ? null
                        : () => unawaited(_askDisconnect(link)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _providerItemLabel(
    BuildContext context,
    ImBridgeChannelProvider entry,
  ) {
    final name = raftText(
      context,
      imBridgeProviderDefinition(entry.id)?.name ?? '',
    );
    final label = entry.accountName == null
        ? name
        : raftFormat(context, '{provider} · {account}', {
            'provider': name,
            'account': entry.accountName,
          });
    return entry.unusableReason == 'needs_attention'
        ? raftFormat(context, '{provider} · Needs attention', {
            'provider': label,
          })
        : label;
  }

  Widget _conversationArea(
    BuildContext context,
    ImBridgeChannelProvider provider,
    String providerName,
    String noun,
  ) {
    final t = RaftTokens.of(context);
    final needsAttention =
        _refusedFor == provider.id ||
        provider.unusableReason == 'needs_attention' ||
        _convAttention;
    if (needsAttention) {
      return RaftBanner(
        key: const ValueKey('im-bridge-dialog-needs-attention'),
        status: RaftBannerRecipeStatus.warning,
        description: raftFormat(
          context,
          'Fix the {provider} connection to choose a {noun}.',
          {'provider': providerName, 'noun': noun},
        ),
        actions: [
          RaftButton(
            label: raftFormat(context, 'Open {provider} connection', {
              'provider': providerName,
            }),
            uiVariant: RaftButtonVariant.outline,
            onPressed: () => _openConnection(provider.id),
          ),
        ],
      );
    }
    if (!provider.usable || _convFailed) {
      return RaftBanner(
        key: const ValueKey('im-bridge-dialog-unavailable'),
        status: RaftBannerRecipeStatus.warning,
        description: raftFormat(
          context,
          "Couldn't load {provider}'s {noun}s.",
          {'provider': providerName, 'noun': noun},
        ),
        actions: [
          RaftButton(
            label: raftText(context, 'Try again'),
            uiVariant: RaftButtonVariant.outline,
            onPressed: () => unawaited(
              provider.usable ? _loadConversations() : _readAgain(),
            ),
          ),
        ],
      );
    }
    if (_convLoading) {
      // ds-allow: a loading spinner centred in the conversation list's height
      return const SizedBox(height: 120, child: Center(child: RaftSpinner()));
    }
    final definition = imBridgeProviderDefinition(provider.id);
    final items = _conversations;
    return Column(
      key: ValueKey('${provider.id}:$_listVersion'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x2,
      children: [
        if (items.isEmpty)
          Text(
            raftFormat(context, '{provider} has no {noun} to choose yet.', {
              'provider': providerName,
              'noun': noun,
            }),
            style: t.scale(RaftTypeScale.footnote, color: t.muted),
          )
        else
          RaftListRowGroup(
            key: const ValueKey('im-bridge-dialog-conversations'),
            children: [
              for (final conversation in items)
                Builder(
                  builder: (context) {
                    final label = imBridgeConversationLabel(
                      provider.id,
                      conversation.name,
                      conversation.id,
                    );
                    final unavailable = conversation.available
                        ? null
                        : imBridgeUnavailableConversation(
                            context,
                            provider.id,
                            conversation.unavailableReason,
                          );
                    final selected = _conversationId == conversation.id;
                    final disabled = _busy != null || !conversation.available;
                    return RaftListRow(
                      key: ValueKey(
                        'im-bridge-dialog-conversation-${provider.id}-${conversation.id}',
                      ),
                      variant: RaftListRowVariant.plain,
                      selected: selected,
                      disabled: disabled,
                      onPressed: disabled
                          ? null
                          : () => _chooseConversation(conversation.id, label),
                      children: [
                        Expanded(
                          child: RaftListRowBody(
                            children: [
                              RaftListRowTitle(label, localize: false),
                              if (unavailable != null)
                                RaftListRowDescription(unavailable, wrap: true),
                            ],
                          ),
                        ),
                        if (selected) const RaftIcon(RaftGlyph.check, size: 16),
                      ],
                    );
                  },
                ),
            ],
          ),
        if (provider.id == 'feishu') ...[
          Text(
            raftText(
              context,
              'Only groups the bot is in are listed. To use another, add the bot to it in Feishu.',
            ),
            style: t.scale(RaftTypeScale.footnote, color: t.muted),
          ),
          Text(
            raftText(
              context,
              "If the Feishu app doesn't have “Read all messages in associated group chat” yet, only messages that @ the bot come into Raft.",
            ),
            style: t.scale(RaftTypeScale.footnote, color: t.muted),
          ),
        ],
        if (definition == null) const SizedBox.shrink(),
      ],
    );
  }
}

class _SavedBanner extends StatelessWidget {
  const _SavedBanner({
    required this.channelLabel,
    required this.link,
    required this.waitingReason,
    required this.busy,
    required this.disabled,
    required this.onStep,
  });

  final String channelLabel;
  final ImBridgeLink link;
  final String? waitingReason;
  final bool busy, disabled;
  final void Function(ImBridgeLinkAction action, ImBridgeLink link) onStep;

  @override
  Widget build(BuildContext context) {
    final display = imBridgeWaitingDisplay(waitingReason);
    final values = imBridgeReasonValues(
      context,
      link.provider,
      link.remoteName,
    );
    final lead = imBridgeSavedLead(
      context,
      channelLabel,
      link.provider,
      link.remoteName,
      display.group == 2,
    );
    final reason = display.group == 2
        ? null
        : waitingReason == 'authorization_unverified' &&
              link.provider == 'slack'
        ? raftText(
            context,
            "Couldn't confirm Slack's authorization. Try again.",
          )
        : display.reason == null
        ? null
        : raftFormat(context, display.reason!, values);
    final step = display.action;
    return RaftBanner(
      key: const ValueKey('im-bridge-dialog-saved'),
      status: RaftBannerRecipeStatus.warning,
      description: reason == null
          ? lead
          : raftFormat(context, '{lead} {reason}', {
              'lead': lead,
              'reason': reason,
            }),
      actions: [
        RaftButton(
          key: ValueKey('im-bridge-dialog-saved-${step.name}'),
          label: raftFormat(
            context,
            imBridgeLinkActionLabels[step] ?? step.name,
            values,
          ),
          uiVariant: RaftButtonVariant.outline,
          busy: busy,
          onPressed: disabled ? null : () => onStep(step, link),
        ),
      ],
    );
  }
}
