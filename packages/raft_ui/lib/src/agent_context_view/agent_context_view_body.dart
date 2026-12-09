import 'dart:async';

import 'package:flutter/widgets.dart';

import '../banner.dart';
import '../design_primitives.dart';
import '../hover_region.dart';
import '../icons.dart';
import '../indicators.dart';
import '../localization.dart';
import '../panel_layout.dart';
import '../panel_notice.dart';
import '../popover_anchor.dart';
import '../popover_surface.dart';
import '../product_empty_state.dart';
import '../raft/avatar.dart';
import '../raft/button.dart';
import '../raft/ui_tokens.dart';
import '../recipes/spinner.g.dart';
import '../space.dart';
import '../theme.dart';
import '../tokens/tokens.dart';
import 'agent_context_view_content.dart';
import 'agent_context_view_messages.dart';
import 'agent_context_view_model.dart';
import 'agent_context_view_steps.dart';
import 'agent_context_view_text.dart';
import 'agent_context_view_viewed_by.dart';

/// Composite key (`agentId:messageId`) identifying one opened context view.
String agentContextViewKey(String agentId, String messageId) =>
    '$agentId:$messageId';

/// Header & source-message info for an open Agent Context View panel/page
/// (matching Web's `OpenAgentContextView`).
@immutable
final class OpenAgentContextView {
  const OpenAgentContextView({
    required this.agentId,
    required this.messageId,
    required this.agentName,
    this.agentAvatarUrl,
    required this.content,
    required this.createdAt,
    this.conversationId = '',
    this.hostChannelId = '',
    this.channelLabel,
    this.isLounge = false,
  });

  final String agentId;
  final String messageId;
  final String agentName;
  final String? agentAvatarUrl;
  final String content;
  final String createdAt;
  final String conversationId;
  final String hostChannelId;

  /// Host channel name (without `#`) or Lounge title.
  final String? channelLabel;

  /// When true, [channelLabel] is shown verbatim (Lounge title); otherwise `#name`.
  final bool isLounge;

  /// Stable key (`agentId:messageId`) for matching in-flight answers.
  String get key => agentContextViewKey(agentId, messageId);

  @override
  bool operator ==(Object other) =>
      other is OpenAgentContextView &&
      other.agentId == agentId &&
      other.messageId == messageId &&
      other.agentName == agentName &&
      other.agentAvatarUrl == agentAvatarUrl &&
      other.content == content &&
      other.createdAt == createdAt &&
      other.conversationId == conversationId &&
      other.hostChannelId == hostChannelId &&
      other.channelLabel == channelLabel &&
      other.isLounge == isLounge;

  @override
  int get hashCode => Object.hash(
    agentId,
    messageId,
    agentName,
    agentAvatarUrl,
    content,
    createdAt,
    conversationId,
    hostChannelId,
    channelLabel,
    isLounge,
  );
}

/// Verified badge + hover/tap explanation popover (`AgentContextViewVerifiedMark.tsx`).
class RaftAgentContextViewVerifiedMark extends StatefulWidget {
  const RaftAgentContextViewVerifiedMark({super.key, required this.source});

  final AgentContextViewSourceKind source;

  @override
  State<RaftAgentContextViewVerifiedMark> createState() =>
      _RaftAgentContextViewVerifiedMarkState();
}

class _RaftAgentContextViewVerifiedMarkState
    extends State<RaftAgentContextViewVerifiedMark> {
  final MenuController _controller = MenuController();
  final GlobalKey _anchorKey = GlobalKey(
    debugLabel: 'agent-context-view-verified-anchor',
  );
  Timer? _openTimer;
  Timer? _closeTimer;
  bool _pinned = false;

  @override
  void dispose() {
    _openTimer?.cancel();
    _closeTimer?.cancel();
    super.dispose();
  }

  void _scheduleHoverOpen() {
    _closeTimer?.cancel();
    if (_controller.isOpen) return;
    _openTimer?.cancel();
    _openTimer = Timer(const Duration(milliseconds: 200), () {
      if (!mounted) return;
      _controller.open();
    });
  }

  void _scheduleHoverClose() {
    _openTimer?.cancel();
    if (_pinned || !_controller.isOpen) return;
    _closeTimer?.cancel();
    _closeTimer = Timer(const Duration(milliseconds: 120), () {
      if (!mounted || _pinned) return;
      _controller.close();
    });
  }

  void _toggleTap() {
    _openTimer?.cancel();
    _closeTimer?.cancel();
    if (_controller.isOpen && _pinned) {
      _pinned = false;
      _controller.close();
    } else {
      _pinned = true;
      _controller.open();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final explanation = widget.source == AgentContextViewSourceKind.captured
        ? raftText(
            context,
            "Recorded by Raft when it was sent, and matched against the agent's next request.",
          )
        : raftText(
            context,
            "Rebuilt from the agent's own session and checked against what the model received.",
          );

    return RaftPopoverAnchor(
      controller: _controller,
      anchorKey: _anchorKey,
      gap: RaftSpace.x1_5,
      onClose: () => _pinned = false,
      popup: RaftHoverRegion(
        onEnter: (_) => _closeTimer?.cancel(),
        onExit: (_) => _scheduleHoverClose(),
        child: RaftPopoverSurface(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: Padding(
              key: const ValueKey('agent-context-view-verified-card'),
              padding: const EdgeInsets.all(RaftSpace.x4),
              child: Text(
                explanation,
                style: t.scale(RaftTypeScale.footnote, color: t.ui.foreground),
              ),
            ),
          ),
        ),
      ),
      builder: (context, controller, child) => RaftHoverRegion(
        onEnter: (_) => _scheduleHoverOpen(),
        onExit: (_) => _scheduleHoverClose(),
        child: KeyedSubtree(
          key: _anchorKey,
          child: RaftBadge(
            key: const ValueKey('agent-context-view-verified'),
            appearance: RaftBadgeRecipeAppearance.soft,
            variant: RaftBadgeRecipeVariant.success,
            label: raftTextZh(context, 'Verified', '已核对'),
            onPressed: _toggleTap,
          ),
        ),
      ),
    );
  }
}

/// Two-line preview of the message whose context is being inspected
/// (`TheMessage` in `AgentContextViewPanel.tsx`).
class RaftAgentContextViewMessagePreview extends StatelessWidget {
  const RaftAgentContextViewMessagePreview({
    super.key,
    required this.view,
    this.avatarBuilder,
    this.formatMessageTime,
  });

  final OpenAgentContextView view;
  final AgentContextViewAvatarBuilder? avatarBuilder;
  final AgentContextViewTimeFormatter? formatMessageTime;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final buildAvatar = avatarBuilder ?? agentContextViewDefaultAvatar;
    final fmtTime =
        formatMessageTime ?? agentContextViewDefaultFormatMessageTime;
    final channelLabel = view.channelLabel;
    final String? channelMeta;
    if (channelLabel == null || channelLabel.isEmpty) {
      channelMeta = null;
    } else if (view.isLounge) {
      channelMeta = channelLabel;
    } else {
      final clean = channelLabel.startsWith('#')
          ? channelLabel.substring(1)
          : channelLabel;
      channelMeta = raftFormat(context, '#{name}', {'name': clean});
    }

    return Padding(
      key: const ValueKey('agent-context-view-message'),
      padding: const EdgeInsets.only(top: RaftSpace.x3, bottom: RaftSpace.x1),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RaftSpace.x2,
          vertical: RaftSpace.x1,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            buildAvatar(
              context,
              isAgent: true,
              name: view.agentName,
              id: view.agentId,
              avatarUrl: view.agentAvatarUrl,
              size: RaftAvatarSize.md,
            ),
            const SizedBox(width: RaftSpace.x3),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: Text(
                          view.agentName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.scale(
                            RaftTypeScale.subhead,
                            weight: FontWeight.w700,
                            color: t.ui.foreground,
                          ),
                        ),
                      ),
                      if (channelMeta != null) ...[
                        const SizedBox(width: RaftSpace.x1_5),
                        Flexible(
                          child: Text(
                            channelMeta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.scale(
                              RaftTypeScale.caption,
                              color: t.ui.foregroundHint,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: RaftSpace.x1_5),
                      Text(
                        fmtTime(view.createdAt),
                        style: t
                            .scale(
                              RaftTypeScale.monoMeta,
                              mono: true,
                              color: t.ui.foregroundHint,
                            )
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                    ],
                  ),
                  Text(
                    view.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.scale(RaftTypeScale.body, color: t.ui.foreground),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Phone-page header (`AgentContextViewPhonePage` in `AgentContextViewPanel.tsx`):
/// Back action, 35px agent avatar, `"Context"` + optional Verified badge +
/// `{agent} · {time}`, and optional Copy raw (`Braces`) action.
class RaftAgentContextViewPhoneHeader extends StatelessWidget {
  const RaftAgentContextViewPhoneHeader({
    super.key,
    required this.view,
    required this.onBack,
    this.verifiedSource,
    this.onCopyRaw,
    this.avatarBuilder,
    this.formatMessageTime,
  });

  final OpenAgentContextView view;
  final VoidCallback onBack;
  final AgentContextViewSourceKind? verifiedSource;
  final VoidCallback? onCopyRaw;
  final AgentContextViewAvatarBuilder? avatarBuilder;
  final AgentContextViewTimeFormatter? formatMessageTime;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final buildAvatar = avatarBuilder ?? agentContextViewDefaultAvatar;
    final fmtTime =
        formatMessageTime ?? agentContextViewDefaultFormatMessageTime;
    final metaStyle = t.scale(
      RaftTypeScale.caption,
      weight: FontWeight.w500,
      color: t.ui.foregroundHint,
    );
    final timeStr = fmtTime(view.createdAt);
    final metaTemplate = raftText(context, '{agent} · {time}');
    final metaSpans = _buildMetaSpans(
      metaTemplate,
      agent: view.agentName,
      time: timeStr,
      baseStyle: metaStyle,
      monoStyle: metaStyle.merge(t.monoFace),
    );

    return RaftPanelHeaderBar(
      title: raftText(context, 'Context'),
      barHeight: RaftLight.headerHeight,
      titleSuffix: verifiedSource != null
          ? RaftAgentContextViewVerifiedMark(source: verifiedSource!)
          : null,
      onBack: onBack,
      backKey: const ValueKey('agent-context-view-back'),
      backTooltip: raftTextKeyed(context, 'Back', 'agentContextView.back'),
      iconSlot: buildAvatar(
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
        if (onCopyRaw != null)
          RaftPanelAction(
            key: const ValueKey('agent-context-view-copy-raw'),
            glyph: RaftGlyph.braces,
            tooltip: raftText(context, 'Copy raw request'),
            onPressed: onCopyRaw,
          ),
      ],
    );
  }

  List<InlineSpan> _buildMetaSpans(
    String template, {
    required String agent,
    required String time,
    required TextStyle baseStyle,
    required TextStyle monoStyle,
  }) {
    final spans = <InlineSpan>[];
    final tokenRe = RegExp(r'\{(agent|time)\}');
    var cursor = 0;
    for (final match in tokenRe.allMatches(template)) {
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
}

/// Complete Agent Context View panel body (`AgentContextViewBody` in
/// `AgentContextViewPanel.tsx`): panel-level notices above a single scroll
/// viewport holding the preview message, loading/content/banner/empty states,
/// sticky Messages toolbar + virtualized rows, and Viewed by.
class RaftAgentContextViewBody extends StatefulWidget {
  const RaftAgentContextViewBody({
    super.key,
    required this.view,
    required this.statusEntry,
    required this.answer,
    this.viewedBy,
    this.currentUserId,
    this.runtimeDisplayName,
    this.avatarBuilder,
    this.formatMessageTime,
    this.formatMediumDateTime,
    this.formatCompactDate,
    this.formatShortDateTime,
    this.onRetry,
    this.onOpenComputer,
    this.onCopyText,
    this.onOpenUrl,
    this.scrollController,
    this.autoScrollToTrigger = true,
  });

  final OpenAgentContextView view;
  final AgentContextViewStatusEntry? statusEntry;
  final AgentContextViewAnswer? answer;
  final List<AgentContextViewRecord>? viewedBy;
  final String? currentUserId;
  final String Function(String runtime)? runtimeDisplayName;
  final AgentContextViewAvatarBuilder? avatarBuilder;
  final AgentContextViewTimeFormatter? formatMessageTime;
  final AgentContextViewTimeFormatter? formatMediumDateTime;
  final AgentContextViewTimeFormatter? formatCompactDate;
  final AgentContextViewTimeFormatter? formatShortDateTime;
  final VoidCallback? onRetry;

  /// When non-null, renders the `"Open computer"` button in the
  /// `newer_session_format` banner (`AgentContextViewOpenComputerAction.tsx`).
  final VoidCallback? onOpenComputer;
  final ValueChanged<String>? onCopyText;
  final ValueChanged<String>? onOpenUrl;
  final ScrollController? scrollController;
  final bool autoScrollToTrigger;

  @override
  State<RaftAgentContextViewBody> createState() =>
      _RaftAgentContextViewBodyState();
}

class _RaftAgentContextViewBodyState extends State<RaftAgentContextViewBody> {
  ScrollController? _ownedScrollController;
  AgentContextViewMessagesController? _messagesController;
  AgentContextView? _boundContext;
  bool _systemOpen = false;
  bool _toolsOpen = false;
  bool _messagesOpen = true;
  bool _initialScrolled = false;

  ScrollController get _scrollController =>
      widget.scrollController ??
      (_ownedScrollController ??= ScrollController());

  @override
  void initState() {
    super.initState();
    _syncMessagesController();
  }

  @override
  void didUpdateWidget(RaftAgentContextViewBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController &&
        widget.scrollController != null) {
      _ownedScrollController?.dispose();
      _ownedScrollController = null;
    }
    _syncMessagesController();
  }

  @override
  void dispose() {
    _messagesController?.removeListener(_onMessagesChanged);
    _messagesController?.dispose();
    _ownedScrollController?.dispose();
    super.dispose();
  }

  void _syncMessagesController() {
    final state = agentContextViewBodyState(widget.statusEntry, widget.answer);
    final nextContext = state is AgentContextViewBodyContent
        ? state.context
        : null;
    if (nextContext == _boundContext) return;
    _messagesController?.removeListener(_onMessagesChanged);
    _messagesController?.dispose();
    _messagesController = null;
    _boundContext = nextContext;
    _initialScrolled = false;
    if (nextContext != null) {
      _messagesController = AgentContextViewMessagesController(nextContext)
        ..addListener(_onMessagesChanged);
      if (widget.autoScrollToTrigger && !_initialScrolled) {
        _initialScrolled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _messagesController?.requestInitialScroll();
        });
      }
    }
  }

  void _onMessagesChanged() {
    if (!mounted) return;
    setState(() {});
    final controller = _messagesController;
    if (controller == null) return;
    final req = controller.takePendingScroll();
    if (req != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        executeAgentContextViewScrollRequest(
          request: req,
          controller: controller,
          scrollController: _scrollController,
        );
      });
    }
  }

  String _bannerMessage(
    BuildContext context,
    AgentContextViewBodyBanner banner, {
    required String computer,
    required String? owner,
    required int days,
  }) {
    final values = <String, Object?>{
      'agent': widget.view.agentName,
      'computer': computer,
      'owner': owner ?? '',
      'days': days,
    };
    if (banner.reason == AgentContextViewBannerReason.readFailed &&
        (owner == null || owner.isEmpty)) {
      return raftFormat(
        context,
        "{computer} couldn't read this context. Try again; if it keeps failing, tell whoever owns {computer}.",
        values,
      );
    }
    if (banner.reason == AgentContextViewBannerReason.tooLarge &&
        banner.tooLargeCause != null) {
      return switch (banner.tooLargeCause!) {
        AgentContextViewTooLargeCause.sessionFile => raftText(
          context,
          "This context is too large to show: this agent's session is too long to rebuild it from.",
        ),
        AgentContextViewTooLargeCause.request => raftText(
          context,
          'This context is too large to show: the request itself is too large.',
        ),
        AgentContextViewTooLargeCause.restoreLimit => raftText(
          context,
          'This context is too large to show: rebuilding it went over the memory or record limit.',
        ),
      };
    }
    return switch (banner.reason) {
      AgentContextViewBannerReason.offline => raftFormat(
        context,
        "{computer} is offline, so this context can't be read right now. Try again once it's back.",
        values,
      ),
      AgentContextViewBannerReason.oldDaemon => raftFormat(
        context,
        'The Raft Computer on {computer} is too old to show contexts. Update it, then try again.',
        values,
      ),
      AgentContextViewBannerReason.statusFailed => raftText(
        context,
        "Couldn't check whether this context can be shown. Try again.",
      ),
      AgentContextViewBannerReason.agentMoved => raftFormat(
        context,
        '{agent} moved to another computer while this was loading. Try again.',
        values,
      ),
      AgentContextViewBannerReason.notFound => agentContextViewFormatIcu(
        context,
        "This message's context is no longer on {computer}: it may be older than {days, plural, one {# day} other {# days}}, or the session record was removed.",
        values,
      ),
      AgentContextViewBannerReason.expired => raftText(
        context,
        'Loading took too long and was stopped. Try again.',
      ),
      AgentContextViewBannerReason.tooLarge => raftText(
        context,
        'This context is too large to show: the request, or the session it would be rebuilt from, is too long.',
      ),
      AgentContextViewBannerReason.readFailed => raftFormat(
        context,
        "{computer} couldn't read this context. Try again; if it keeps failing, tell {owner}, who owns {computer}.",
        values,
      ),
      AgentContextViewBannerReason.contextMismatch => raftText(
        context,
        "This context can't be shown. Rebuilding it from the agent's session didn't match what the model received, and showing it anyway could mislead.",
      ),
      AgentContextViewBannerReason.mediaRemoved => raftText(
        context,
        "This request was sent again with its images and files removed, so a rebuild wouldn't match what the model received.",
      ),
      AgentContextViewBannerReason.newerSessionFormat => raftFormat(
        context,
        'Update Raft on {computer} to show this session.',
        values,
      ),
      AgentContextViewBannerReason.notRecorded => raftText(
        context,
        "Raft didn't record this request: recording was off, or it failed, when it was sent. Later requests are recorded while it's on.",
      ),
    };
  }

  List<Widget> _buildTopNotices(
    BuildContext context,
    AgentContextViewBodyState state,
  ) {
    final fmtRuntime =
        widget.runtimeDisplayName ?? agentContextViewDefaultRuntimeDisplayName;
    final notices = <Widget>[];
    if (state is AgentContextViewBodyLoading) {
      notices.add(
        RaftPanelNotice(
          key: const ValueKey('agent-context-view-loading'),
          status: RaftPanelNoticeRecipeStatus.info,
          leading: const Padding(
            padding: EdgeInsets.only(top: RaftSpace.half),
            child: RaftSpinner(recipeSize: RaftSpinnerRecipeSize.sm),
          ),
          content: (context, style) =>
              Text(raftText(context, 'Loading…'), style: style),
        ),
      );
    } else if (state is AgentContextViewBodyContent) {
      final ctx = state.context;
      if (ctx.trigger == null) {
        notices.add(
          RaftPanelNotice(
            key: const ValueKey('agent-context-view-no-trigger'),
            status: RaftPanelNoticeRecipeStatus.info,
            leading: const Padding(
              padding: EdgeInsets.only(top: RaftSpace.half),
              child: RaftIcon(RaftGlyph.searchX, size: 16),
            ),
            content: (context, style) => Text(
              raftFormat(
                context,
                "We couldn't find the call that sent this message in this request. This is the last request {agent} made before sending it.",
                {'agent': widget.view.agentName},
              ),
              style: style,
            ),
          ),
        );
      }
      if (ctx.verification == AgentContextViewVerification.countMatched) {
        notices.add(
          RaftPanelNotice(
            key: const ValueKey('agent-context-view-count-matched'),
            status: RaftPanelNoticeRecipeStatus.info,
            leading: const Padding(
              padding: EdgeInsets.only(top: RaftSpace.half),
              child: RaftIcon(RaftGlyph.info, size: 16),
            ),
            content: (context, style) => Text(
              raftFormat(
                context,
                "Rebuilt from this agent's {runtime} session. The system prompt and tools match what the model received exactly; the messages were checked only by count, so a small difference, such as an image the runtime swapped for text, wouldn't show here.",
                {'runtime': fmtRuntime(ctx.runtime)},
              ),
              style: style,
            ),
          ),
        );
      }
      if (ctx.verification == null &&
          !(ctx.source.kind == AgentContextViewSourceKind.captured &&
              ctx.trigger == null)) {
        notices.add(
          RaftPanelNotice(
            key: const ValueKey('agent-context-view-unverified'),
            status: RaftPanelNoticeRecipeStatus.info,
            leading: const Padding(
              padding: EdgeInsets.only(top: RaftSpace.half),
              child: RaftIcon(RaftGlyph.info, size: 16),
            ),
            content: (context, style) => Text(
              ctx.source.kind == AgentContextViewSourceKind.captured
                  ? raftText(
                      context,
                      "Raft recorded this when the request was sent, but couldn't confirm that this request is what sent the message.",
                    )
                  : raftFormat(
                      context,
                      "Rebuilt from the {runtime} runtime's own session. It couldn't be checked against what the model actually received.",
                      {'runtime': fmtRuntime(ctx.runtime)},
                    ),
              style: style,
            ),
          ),
        );
      }
    }
    return notices;
  }

  List<Widget> _buildContentSlivers(
    BuildContext context,
    AgentContextView ctx,
    AgentContextViewStatus? status,
  ) {
    final controller = _messagesController!;
    final chars = agentContextViewSectionChars(ctx);
    final margin = agentContextViewColumnMargin(context);
    final sent = AgentContextViewSentMessage(
      content: widget.view.content,
      createdAt: widget.view.createdAt,
    );
    final systemMeta = agentContextViewSectionMeta(
      context,
      countLabel: agentContextViewFormatIcu(
        context,
        '{count, plural, one {# block} other {# blocks}}',
        {'count': ctx.system.length},
      ),
      characters: chars.system,
    );
    final toolsMeta = agentContextViewSectionMeta(
      context,
      countLabel: agentContextViewFormatNumber(context, ctx.tools.length),
      characters: chars.tools,
    );
    final messagesMeta = agentContextViewSectionMeta(
      context,
      countLabel: agentContextViewFormatNumber(context, ctx.messages.length),
      characters: chars.messages,
    );
    final rows = controller.rows;
    final search = controller.search;

    return [
      SliverToBoxAdapter(
        child: Column(
          key: const ValueKey('agent-context-view-content'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RaftAgentContextViewFactsSection(
              contextData: ctx,
              computerName: status?.computer?.name,
              retainedSince: status?.retainedSince,
              runtimeDisplayName: widget.runtimeDisplayName,
              formatMediumDateTime: widget.formatMediumDateTime,
              formatCompactDate: widget.formatCompactDate,
            ),
            RaftAgentContextViewSectionHeader(
              key: const ValueKey('agent-context-view-system-toggle'),
              title: raftText(context, 'System prompt'),
              meta: systemMeta,
              open: _systemOpen,
              onToggle: () => setState(() => _systemOpen = !_systemOpen),
              bottomPadding: !_systemOpen,
            ),
            if (_systemOpen)
              RaftAgentContextViewSystemBlocks(
                blocks: ctx.system,
                onOpenUrl: widget.onOpenUrl,
              ),
            RaftAgentContextViewSectionHeader(
              key: const ValueKey('agent-context-view-tools-toggle'),
              title: raftText(context, 'Tools'),
              meta: toolsMeta,
              open: _toolsOpen,
              onToggle: () => setState(() => _toolsOpen = !_toolsOpen),
              bottomPadding: !_toolsOpen,
            ),
            if (_toolsOpen)
              RaftAgentContextViewToolsList(
                tools: ctx.tools,
                onOpenUrl: widget.onOpenUrl,
              ),
            RaftAgentContextViewSectionHeader(
              key: const ValueKey('agent-context-view-messages-toggle'),
              title: raftText(context, 'Messages'),
              meta: messagesMeta,
              open: _messagesOpen,
              onToggle: () => setState(() => _messagesOpen = !_messagesOpen),
              bottomPadding: !_messagesOpen,
            ),
          ],
        ),
      ),
      if (_messagesOpen) ...[
        const SliverToBoxAdapter(child: SizedBox(height: RaftSpace.x2)),
        PinnedHeaderSliver(
          child: RaftAgentContextViewToolbar(
            filter: controller.filter,
            counts: controller.counts,
            onFilter: controller.setFilter,
            onQuery: controller.setQuery,
            onStep: controller.stepMatch,
            active: search?.active,
            total: search?.matches.total,
            hasTrigger: ctx.trigger != null,
            onJump: controller.jump,
          ),
        ),
        if (rows.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: margin,
                vertical: RaftSpace.x3,
              ),
              child: RaftAgentContextViewHint(
                key: const ValueKey('agent-context-view-filter-empty'),
                text: raftText(
                  context,
                  'No messages to show with this filter.',
                ),
              ),
            ),
          )
        else
          SliverList.builder(
            key: const ValueKey('agent-context-view-message-list'),
            itemCount: rows.length,
            itemBuilder: (context, index) =>
                buildAgentContextViewMessageRowItem(
                  controller: controller,
                  rowIndex: index,
                  agentName: widget.view.agentName,
                  agentAvatarUrl: widget.view.agentAvatarUrl,
                  sent: sent,
                  avatarBuilder: widget.avatarBuilder,
                  formatMessageTime: widget.formatMessageTime,
                  onCopyText: widget.onCopyText,
                  onOpenUrl: widget.onOpenUrl,
                ),
          ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final state = agentContextViewBodyState(widget.statusEntry, widget.answer);
    final status = widget.statusEntry is AgentContextViewStatusEntryLoaded
        ? (widget.statusEntry! as AgentContextViewStatusEntryLoaded).status
        : null;
    final failed = widget.answer is AgentContextViewAnswerFailed
        ? widget.answer! as AgentContextViewAnswerFailed
        : null;
    final computer = failed?.computer ?? status?.computer;
    final owner = failed?.computer != null
        ? failed!.computerOwner
        : status?.computerOwner;
    final pending =
        widget.statusEntry is AgentContextViewStatusEntryLoading ||
        widget.answer is AgentContextViewAnswerLoading;
    final inset = agentContextViewSurfaceInset(context);
    final margin = agentContextViewColumnMargin(context);

    final slivers = <Widget>[
      SliverToBoxAdapter(
        child: RaftAgentContextViewMessagePreview(
          view: widget.view,
          avatarBuilder: widget.avatarBuilder,
          formatMessageTime: widget.formatMessageTime,
        ),
      ),
    ];

    switch (state) {
      case AgentContextViewBodyLoading():
        slivers.add(const SliverToBoxAdapter(child: _LoadingBody()));
      case AgentContextViewBodyGone():
        break;
      case AgentContextViewBodyContent(context: final ctx):
        slivers.addAll(_buildContentSlivers(context, ctx, status));
      case final AgentContextViewBodyBanner banner:
        final message = _bannerMessage(
          context,
          banner,
          computer: computer?.name ?? '',
          owner: owner?.name,
          days: status?.retentionDays ?? agentContextViewDefaultRetentionDays,
        );
        final isRecovery =
            banner.retry ||
            banner.reason == AgentContextViewBannerReason.oldDaemon ||
            banner.reason == AgentContextViewBannerReason.newerSessionFormat;
        final Widget? action;
        if (banner.retry) {
          action = RaftButton(
            key: const ValueKey('agent-context-view-retry'),
            label: raftTextKeyed(context, 'Retry', 'agentContextView.retry'),
            uiVariant: RaftButtonVariant.standard,
            uiSize: RaftButtonSize.md,
            loading: pending,
            onPressed: pending ? null : widget.onRetry,
          );
        } else if (banner.reason ==
                AgentContextViewBannerReason.newerSessionFormat &&
            widget.onOpenComputer != null) {
          action = RaftButton(
            key: const ValueKey('agent-context-view-open-computer'),
            label: raftText(context, 'Open computer'),
            uiVariant: RaftButtonVariant.standard,
            uiSize: RaftButtonSize.md,
            onPressed: widget.onOpenComputer,
          );
        } else {
          action = null;
        }
        slivers.add(
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                inset,
                RaftSpace.x2,
                inset,
                RaftSpace.x4,
              ),
              child: RaftBanner(
                key: ValueKey('agent-context-view-${banner.reason.name}'),
                status: RaftBannerRecipeStatus.warning,
                glyph: RaftGlyph.triangleAlert,
                title: isRecovery ? null : message,
                description: isRecovery ? message : '',
                action: action,
              ),
            ),
          ),
        );
      case AgentContextViewBodyEmpty(:final reason):
        final (glyph, title) = switch (reason) {
          AgentContextViewEmptyReason.unsupportedRuntime => (
            RaftGlyph.circleSlash,
            raftText(context, 'Not available for this runtime'),
          ),
          AgentContextViewEmptyReason.noSession => (
            RaftGlyph.fileClock,
            raftText(context, 'No session record yet'),
          ),
          AgentContextViewEmptyReason.noComputer => (
            RaftGlyph.monitorOff,
            raftTextKeyed(
              context,
              'Not on a computer',
              'agentContextView.noComputer.title',
            ),
          ),
        };
        slivers.add(
          SliverToBoxAdapter(
            child: ConstrainedBox(
              key: ValueKey('agent-context-view-${reason.name}'),
              constraints: const BoxConstraints(minHeight: 420),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: margin),
                child: RaftProductEmptyState(
                  title: title,
                  titleHeading: true,
                  icon: (context, size, color) =>
                      RaftIcon(glyph, size: size, color: color),
                ),
              ),
            ),
          ),
        );
    }

    if (widget.viewedBy != null &&
        widget.viewedBy!.isNotEmpty &&
        state is! AgentContextViewBodyLoading) {
      slivers.add(
        SliverToBoxAdapter(
          child: RaftAgentContextViewViewedBy(
            views: widget.viewedBy!,
            currentUserId: widget.currentUserId,
            avatarBuilder: widget.avatarBuilder,
            formatShortDateTime: widget.formatShortDateTime,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._buildTopNotices(context, state),
        Expanded(
          child: CustomScrollView(
            controller: _scrollController,
            slivers: slivers,
          ),
        ),
      ],
    );
  }
}

class _LoadingBody extends StatelessWidget {
  const _LoadingBody();

  static const _factWidths = [96.0, 128.0, 80.0, 112.0, 96.0];

  @override
  Widget build(BuildContext context) {
    final inset = agentContextViewSurfaceInset(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            inset,
            RaftSpace.x3,
            inset,
            RaftSpace.x4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x3,
            children: [
              for (final width in _factWidths)
                Row(
                  spacing: RaftSpace.x4,
                  children: [
                    const RaftSkeleton(
                      variant: RaftSkeletonVariant.line,
                      width: 96,
                      height: 10,
                      fromRecipe: true,
                    ),
                    RaftSkeleton(
                      variant: RaftSkeletonVariant.line,
                      width: width,
                      fromRecipe: true,
                    ),
                  ],
                ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: inset,
            vertical: RaftSpace.x4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x4,
            children: [
              for (var i = 0; i < 3; i++)
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: RaftSpace.x3,
                  children: [
                    RaftSkeleton(
                      variant: RaftSkeletonVariant.circle,
                      width: 36,
                      height: 36,
                      fromRecipe: true,
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(top: RaftSpace.x1),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: RaftSpace.x2,
                          children: [
                            RaftSkeleton(
                              variant: RaftSkeletonVariant.line,
                              width: 96,
                              fromRecipe: true,
                            ),
                            RaftSkeleton(
                              variant: RaftSkeletonVariant.block,
                              width: double.infinity,
                              height: 64,
                              fromRecipe: true,
                            ),
                          ],
                        ),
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
}
