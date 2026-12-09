// Host widget for Agent Context View (`W45-15-15`), mirroring Web v1.45:
// - `components/agentContextView/AgentContextViewPanel.tsx` (desktop side card
//   + phone overlay page + focus restore + Copy raw toast)
// - `components/agentContextView/useAgentContextViewComputerLink.ts`
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/raft_location.dart';
import '../data/source_time_formatter.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart';
import 'agent_context_view_store.dart';
import 'agent_runtime_labels.dart';
import 'management_support.dart' show managementLaunch;
import 'mobile_route_gate.dart';
import 'sender_avatar_projection.dart';

/// Full-viewport root phone overlay for Agent Context View, mounted at the top
/// of [WorkspaceTaskHost] so it covers `mobilePageHeader`, phone threads,
/// `ChannelSideArea` overlays (`Tasks`/`Files`), and bottom navigation
/// (matching Web v1.45 `AgentContextViewPhonePage` Radix `<Dialog>`).
class AgentContextViewPhoneOverlay extends StatelessWidget {
  const AgentContextViewPhoneOverlay({super.key, required this.controller});

  final WorkspaceController controller;

  @override
  Widget build(BuildContext context) {
    final currentRoute = ModalRoute.isCurrentOf(context) ?? true;
    final store = AgentContextViewStore.of(controller);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        if (!RaftAdaptiveWorkspace.compactOf(context) ||
            !currentRoute ||
            MobileRouteGate.coveredReader(context)() ||
            store.open == null) {
          return const SizedBox.shrink();
        }
        final t = RaftTokens.of(context);
        return Positioned.fill(
          key: const ValueKey('agent-context-view-phone-overlay'),
          child: BlockSemantics(
            child: RaftStatusBarHost.overlay(
              child: ColoredBox(
                color: t.ui.layerCanvas,
                child: SafeArea(
                  child: RaftBackDismiss(
                    onDismiss: store.close,
                    child: AgentContextViewHost(
                      controller: controller,
                      compact: true,
                      onBack: store.close,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Host for [RaftAgentContextViewBody], mounted either in the desktop side
/// column (`ChannelSideSection.context`) or as a full-screen phone overlay
/// (`compact: true`).
class AgentContextViewHost extends StatefulWidget {
  const AgentContextViewHost({
    super.key,
    required this.controller,
    this.compact = false,
    this.onBack,
    this.headerWrapper,
    this.openUrl,
    this.copyToClipboard,
  });

  final WorkspaceController controller;

  /// When true, renders the phone overlay header ([RaftAgentContextViewPhoneHeader])
  /// with Back first and no Close `X`.
  final bool compact;

  /// Overrides the Back / Dismiss action; defaults to `AgentContextViewStore.of(controller).close`.
  final VoidCallback? onBack;

  /// Wraps the desktop header (e.g. `ChannelSideArea`'s drag handle).
  final Widget Function(BuildContext, Widget)? headerWrapper;

  /// Injectable URL opener for tests; defaults to [managementLaunch].
  final Future<void> Function(String url)? openUrl;

  /// Injectable clipboard writer for tests; defaults to [Clipboard.setData].
  final Future<void> Function(String text)? copyToClipboard;

  @override
  State<AgentContextViewHost> createState() => _AgentContextViewHostState();
}

class _AgentContextViewHostState extends State<AgentContextViewHost> {
  static final _metaTokenRe = RegExp(r'\{(agent|time)\}');

  final _scope = FocusScopeNode(debugLabel: 'agent context view');
  FocusNode? _opener;
  late AgentContextViewStore _store;
  late Listenable _listenable;
  (String, String?, SourceTimeFormat?, SourceTimeFormat?)? _timeFormatterKey;
  SourceTimeFormatter? _cachedTimeFormatter;

  WorkspaceController get w => widget.controller;

  @override
  void initState() {
    super.initState();
    _bind();
    _opener = FocusManager.instance.primaryFocus;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scope.requestFocus();
    });
  }

  void _bind() {
    _store = AgentContextViewStore.of(w);
    _listenable = Listenable.merge([_store, w, w.services.entityDirectory]);
    if (w.can('viewMachines')) {
      w.services.entityDirectory.ensure(const [WorkspaceEntityKind.computers]);
    }
  }

  @override
  void didUpdateWidget(AgentContextViewHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _bind();
    }
  }

  @override
  void dispose() {
    final restore =
        _scope.hasFocus || FocusManager.instance.primaryFocus == null;
    _scope.dispose();
    if (restore) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final back = _opener;
        if (back != null && back.context != null && back.canRequestFocus) {
          back.requestFocus();
        }
      });
    }
    super.dispose();
  }

  void _dismiss() => (widget.onBack ?? _store.close)();

  SourceTimeFormatter _timeFormatter(BuildContext context) {
    final user = w.client.user;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final preferredTimezone =
        user?.string('preferredTimezone') ?? user?.string('timezone');
    final preferredTimeFormat = sourceTimeFormatPreference(
      user?.string('preferredTimeFormat') ?? user?.string('timeFormat'),
    );
    final systemTimeFormat = MediaQuery.alwaysUse24HourFormatOf(context)
        ? SourceTimeFormat.twentyFourHour
        : null;
    final key = (
      locale,
      preferredTimezone,
      preferredTimeFormat,
      systemTimeFormat,
    );
    if (_timeFormatterKey != key) {
      _timeFormatterKey = key;
      _cachedTimeFormatter = null;
    }
    return _cachedTimeFormatter ??= SourceTimeFormatter(
      locale: locale,
      preferredTimezone: preferredTimezone,
      preferredTimeFormat: preferredTimeFormat,
      systemTimeFormat: systemTimeFormat,
    );
  }

  Widget _buildAvatar(
    BuildContext context, {
    required bool isAgent,
    required String name,
    String? id,
    String? avatarUrl,
    required RaftAvatarSize size,
    bool humanPlaceholder = false,
  }) {
    if (!isAgent && humanPlaceholder) {
      return RaftStickerAvatar(
        size: size,
        type: RaftAvatarType.human,
        child: RaftAvatarPlaceholder(size: size),
      );
    }
    final hasId = id != null && id.isNotEmpty;
    final directory = w.services.entityDirectory;
    final projection = projectSenderAvatar(
      origin: w.client.origin,
      senderId: id ?? '',
      senderType: isAgent ? 'agent' : 'user',
      agents: hasId && isAgent
          ? directory.rows(WorkspaceEntityKind.agents)
          : const [],
      members: hasId && !isAgent
          ? directory.rows(WorkspaceEntityKind.members)
          : const [],
      currentUser: hasId && !isAgent ? w.client.user?.json : null,
      carriedAvatarUrl: avatarUrl,
    );
    return RaftStickerAvatar(
      size: size,
      type: isAgent ? RaftAvatarType.agent : RaftAvatarType.human,
      child: RaftAvatarContent(
        name: name,
        kind: isAgent
            ? RaftAvatarContentKind.agent
            : RaftAvatarContentKind.human,
        pixelKey: projection.pixelKey,
        uploadedUrl: projection.uploadedUrl,
      ),
    );
  }

  Future<void> _copyRaw(BuildContext context, String raw) async {
    final write =
        widget.copyToClipboard ??
        (text) => Clipboard.setData(ClipboardData(text: text));
    try {
      await write(raw);
      if (context.mounted) {
        showRaftToast(
          context,
          raftText(context, 'Raw request copied'),
          tone: RaftToastRecipeTone.success,
        );
      }
    } catch (_) {
      if (context.mounted) {
        showRaftToast(
          context,
          raftText(context, "Couldn't copy the raw request"),
          tone: RaftToastRecipeTone.error,
        );
      }
    }
  }

  void _copyText(String text) {
    final write =
        widget.copyToClipboard ??
        (value) => Clipboard.setData(ClipboardData(text: value));
    unawaited(write(text).catchError((_) {}));
  }

  void _openUrl(BuildContext context, String url) {
    final launch = widget.openUrl ?? managementLaunch;
    unawaited(() async {
      try {
        await launch(url);
      } catch (_) {
        if (context.mounted) {
          showRaftToast(
            context,
            raftText(context, 'Could not open this address.'),
            tone: RaftToastRecipeTone.error,
          );
        }
      }
    }());
  }

  void _openComputer(String computerId) {
    if (!w.can('viewMachines')) return;
    _store.close();
    if (w.location.profile != null) {
      w.closeProfile();
    }
    w.navigation.navigate(
      RaftLocation.at(
        serverSlug: w.location.serverSlug,
        route: RaftRoute.computer,
        entityId: computerId,
      ),
    );
    w.closeThread(navigate: false);
  }

  Widget _buildDesktopHeader(
    BuildContext context, {
    required OpenAgentContextView view,
    required AgentContextViewSourceKind? verifiedSource,
    required String? raw,
    required SourceTimeFormatter formatter,
  }) {
    final t = RaftTokens.of(context);
    final chrome = RaftPanelHeaderChrome.maybeOf(context);
    final effectiveBack = widget.onBack ?? chrome?.onBack;
    final moves = chrome?.moves ?? const <RaftMenuEntry>[];
    final chromeActions = chrome?.actions ?? const <Widget>[];
    final metaStyle = t.scale(
      RaftTypeScale.caption,
      weight: FontWeight.w500,
      color: t.ui.foregroundHint,
    );
    final metaTemplate = raftText(context, '{agent} · {time}');
    final metaSpans = _buildMetaSpans(
      metaTemplate,
      agent: view.agentName,
      time: formatter.messageTime(view.createdAt),
      baseStyle: metaStyle,
      monoStyle: metaStyle.merge(t.monoFace),
    );
    final bar = RaftPanelHeaderBar(
      key: const ValueKey('agent-context-view-header'),
      title: raftText(context, 'Context'),
      titleSuffix: verifiedSource != null
          ? RaftAgentContextViewVerifiedMark(source: verifiedSource)
          : null,
      background: t.colors['layer-canvas'],
      bottomRule: true,
      bottomBorder: RaftSidePanelFrame.headerRule(t),
      onBack: effectiveBack,
      backKey: const ValueKey('agent-context-view-back'),
      backTooltip: raftTextKeyed(context, 'Back', 'agentContextView.back'),
      iconSlot: _buildAvatar(
        context,
        isAgent: true,
        name: view.agentName,
        id: view.agentId,
        avatarUrl: view.agentAvatarUrl,
        size: RaftAvatarSize.md,
      ),
      iconAlwaysVisible: true,
      metaSlot: Text.rich(
        TextSpan(style: metaStyle, children: metaSpans),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        if (raw != null)
          RaftPanelAction(
            key: const ValueKey('agent-context-view-copy-raw'),
            glyph: RaftGlyph.braces,
            tooltip: raftText(context, 'Copy raw request'),
            onPressed: () => unawaited(_copyRaw(context, raw)),
          ),
        if (moves.isNotEmpty)
          RaftOverflowMenuButton(
            key: const Key('channel-context-move'),
            tooltip: raftText(context, 'More actions'),
            entries: moves,
          ),
        ...chromeActions,
        if (effectiveBack == null)
          RaftPanelAction(
            key: const ValueKey('agent-context-view-close'),
            glyph: RaftGlyph.x,
            tooltip: raftText(context, 'Close context'),
            onPressed: _store.close,
          ),
      ],
    );
    return widget.headerWrapper?.call(context, bar) ??
        chrome?.wrap?.call(context, bar) ??
        bar;
  }

  List<InlineSpan> _buildMetaSpans(
    String template, {
    required String agent,
    required String time,
    required TextStyle baseStyle,
    required TextStyle monoStyle,
  }) {
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final match in _metaTokenRe.allMatches(template)) {
      if (match.start > cursor) {
        spans.add(
          TextSpan(
            text: template.substring(cursor, match.start),
            style: baseStyle,
          ),
        );
      }
      if (match.group(1) == 'agent') {
        spans.add(TextSpan(text: agent, style: baseStyle));
      } else {
        spans.add(TextSpan(text: time, style: monoStyle));
      }
      cursor = match.end;
    }
    if (cursor < template.length) {
      spans.add(TextSpan(text: template.substring(cursor), style: baseStyle));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _listenable,
      builder: (context, _) {
        final open = _store.open;
        if (open == null) return const SizedBox.shrink();

        final t = RaftTokens.of(context);
        final formatter = _timeFormatter(context);
        final statusEntry = _store.statusEntryFor(open.agentId);
        final answer =
            _store.answerFor(open.key) ?? const AgentContextViewAnswerLoading();
        final viewedBy = _store.viewedByFor(open.key);
        final verifiedSource = _store.verifiedSource;
        final raw = answer is AgentContextViewAnswerOk ? answer.raw : null;

        final status = statusEntry is AgentContextViewStatusEntryLoaded
            ? statusEntry.status
            : null;
        final failed = answer is AgentContextViewAnswerFailed ? answer : null;
        final computerId = failed?.computer?.id ?? status?.computer?.id;
        final canOpenComputer =
            computerId != null &&
            computerId.isNotEmpty &&
            w.can('viewMachines') &&
            w.services.entityDirectory.computer(computerId) != null;

        final header = widget.compact
            ? RaftAgentContextViewPhoneHeader(
                view: open,
                onBack: _dismiss,
                verifiedSource: verifiedSource,
                onCopyRaw: raw != null
                    ? () => unawaited(_copyRaw(context, raw))
                    : null,
                buildAvatar: _buildAvatar,
                formatMessageTime: formatter.messageTime,
              )
            : _buildDesktopHeader(
                context,
                view: open,
                verifiedSource: verifiedSource,
                raw: raw,
                formatter: formatter,
              );

        final body = FocusScope(
          node: _scope,
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            label: raftText(context, 'Context'),
            child: ColoredBox(
              key: ValueKey(
                widget.compact
                    ? 'agent-context-view-page'
                    : 'agent-context-view-section',
              ),
              color: t.colors['layer-canvas']!,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  Expanded(
                    child: RaftAgentContextViewBody(
                      key: ValueKey(open.key),
                      view: open,
                      statusEntry: statusEntry,
                      answer: answer,
                      viewedBy: viewedBy,
                      currentUserId: w.client.user?.id,
                      runtimeDisplayName: runtimeDisplayNameOf,
                      buildAvatar: _buildAvatar,
                      formatMessageTime: formatter.messageTime,
                      formatMediumDateTime: formatter.mediumDateTime,
                      formatCompactDate: formatter.compactDate,
                      formatShortDateTime: formatter.shortDateTime,
                      onRetry: () => unawaited(_store.retry()),
                      onOpenComputer: canOpenComputer
                          ? () => _openComputer(computerId)
                          : null,
                      onCopyText: _copyText,
                      onOpenUrl: (url) => _openUrl(context, url),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        if (!widget.compact) return body;
        return Actions(
          actions: {
            DismissIntent: CallbackAction<DismissIntent>(
              onInvoke: (_) {
                _dismiss();
                return null;
              },
            ),
          },
          child: body,
        );
      },
    );
  }
}
