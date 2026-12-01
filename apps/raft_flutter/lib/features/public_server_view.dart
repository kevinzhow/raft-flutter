import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/message_translation_store.dart';
import '../data/display_language_preferences.dart';
import '../data/source_time_formatter.dart';
import '../data/workspace_controller.dart';
import '../platform/content_links.dart';
import '../data/user_error.dart';
import 'chinese_community.dart';
import 'community_join.dart' show communityServerSlug, joinCommunity;
import 'custom_protocol_link.dart';
import 'management_support.dart';
import 'public_attachments.dart';
import 'public_avatar_url.dart';
import 'public_rich_message.dart';
import 'public_translation.dart';
import 'public_server_panels.dart';
import 'public_server_settings.dart';
import 'sender_avatar_projection.dart';

List<T> _parsePublicList<T>(Object? raw, T? Function(Object?) parse) => [
  for (final item in raw as List? ?? const []) ?parse(item),
];

@immutable
class PublicServerMessage {
  const PublicServerMessage({
    required this.id,
    required this.senderType,
    required this.author,
    required this.content,
    required this.createdAt,
    required this.messageType,
    this.description,
    this.avatarUrl,
    this.threadId,
    this.replyCount = 0,
    this.attachments = const [],
    this.mentions = const [],
    this.reactions = const [],
    this.lastReplyAt,
    this.latestReplies = const [],
  });

  factory PublicServerMessage.fromJson(Map<String, dynamic> json) {
    final sender = managementMap(json['sender']);
    return PublicServerMessage(
      id: '${json['id']}',
      senderType: '${json['senderType']}',
      author: '${sender['displayName'] ?? ''}',
      description: sender['description'] as String?,
      avatarUrl: sender['avatarUrl'] as String?,
      messageType: '${json['messageType'] ?? 'chat'}',
      content: '${json['content'] ?? ''}',
      createdAt: DateTime.tryParse('${json['createdAt']}'),
      threadId: json['threadId'] as String?,
      replyCount: int.tryParse('${json['replyCount']}') ?? 0,
      attachments: _parsePublicList(
        json['attachments'],
        PublicAttachment.tryParse,
      ),
      mentions: _parsePublicList(json['mentions'], PublicMention.tryParse),
      reactions: _parsePublicList(json['reactions'], PublicReaction.tryParse),
      lastReplyAt: DateTime.tryParse('${json['lastReplyAt']}'),
      latestReplies: _parsePublicList(
        json['latestReplies'],
        PublicThreadReply.tryParse,
      ),
    );
  }
  final String id, senderType, author, content, messageType;
  final String? description, avatarUrl, threadId;
  final DateTime? createdAt;
  final int replyCount;

  final List<PublicAttachment> attachments;
  final List<PublicMention> mentions;
  final List<PublicReaction> reactions;
  final DateTime? lastReplyAt;
  final List<PublicThreadReply> latestReplies;

  String get senderKey => 'public:$senderType:$author:${avatarUrl ?? ''}';
}

@immutable
class PublicServerAccount {
  const PublicServerAccount({
    required this.servers,
    required this.onSelect,
    this.settings,
  });

  PublicServerAccount.of(
    WorkspaceController controller, {
    required this.onSelect,
    required RaftAppearance appearance,
    required Future<void> Function(RaftAppearance) onAppearance,
    required Future<void> Function() onLogout,
  }) : servers = controller.servers,
       settings = PublicSettingsAccount(
         controller: controller,
         appearance: appearance,
         onAppearance: (next) => unawaited(onAppearance(next)),
         onLogout: onLogout,
       );

  final PublicSettingsAccount? settings;

  final List<RaftRecord> servers;

  final void Function(RaftRecord server) onSelect;
}

class PublicServerMemory {
  PublicServerMemory._();
  static const _servers = 8, _pages = 64;
  static final _server = <String, Map<String, dynamic>>{};
  static final _messages = <String, List<PublicServerMessage>>{};

  static String key(RaftClient client, String slug) =>
      '${client.origin}|${client.user?.id}|$slug';

  static void _putLru<T>(Map<String, T> cache, String key, T value, int limit) {
    cache.remove(key);
    cache[key] = value;
    while (cache.length > limit) {
      cache.remove(cache.keys.first);
    }
  }

  static Map<String, dynamic>? server(String key) => _server[key];
  static void rememberServer(String key, Map<String, dynamic> data) =>
      _putLru(_server, key, data, _servers);

  static List<PublicServerMessage>? messages(String key, String page) =>
      _messages['$key|$page'];
  static void rememberMessages(
    String key,
    String page,
    List<PublicServerMessage> rows,
  ) => _putLru(
    _messages,
    '$key|$page',
    List<PublicServerMessage>.unmodifiable(rows),
    _pages,
  );

  static void forget(String key) {
    _server.remove(key);
    _messages.removeWhere((id, _) => id.startsWith('$key|'));
  }

  @visibleForTesting
  static void clear() {
    _server.clear();
    _messages.clear();
  }
}

void _ignore() {}

class PublicServerView extends StatefulWidget {
  const PublicServerView({
    super.key,
    required this.client,
    required this.slug,
    required this.onUnavailable,
    this.onSignIn = _ignore,
    this.onRegister = _ignore,
    this.initialChannelId,
    this.account,
    this.appearance,
    this.onAppearance,
    this.displayLanguage,
    this.appVersion = const String.fromEnvironment('RAFT_APP_VERSION'),
    this.documentationUrl = 'https://docs.raft.build',
  });
  final RaftClient client;
  final String slug;

  final String? initialChannelId;
  final VoidCallback onSignIn, onRegister, onUnavailable;

  final PublicServerAccount? account;

  final RaftAppearance? appearance;
  final ValueChanged<RaftAppearance>? onAppearance;
  final DisplayLanguagePreferences? displayLanguage;

  final String? appVersion;
  final String documentationUrl;
  @override
  State<PublicServerView> createState() => _PublicServerViewState();
}

class _PublicServerViewState extends State<PublicServerView> {
  bool get authenticated => widget.account != null;
  DisplayLanguagePreferences? localDisplayLanguage;
  DisplayLanguagePreferences get displayLanguage =>
      widget.displayLanguage ??
      (localDisplayLanguage ??= DisplayLanguagePreferences());
  Map<String, dynamic>? server;
  List<Map<String, dynamic>> channels = [];
  String? selectedId;
  List<PublicServerMessage> messages = [];
  bool loadingMessages = false, hasOlder = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Page load error: cleared at the start of every server/messages/older load and on a server reload.
  String error = '';
  int serverRequest = 0, messageRequest = 0;

  bool settings = false;

  late bool phoneChannel = widget.initialChannelId != null;

  MessageTranslationStore? translations;
  PublicLocalPreferences? localPrefs;
  bool ownsTranslations = false;

  late String settingsTab = widget.account?.settings != null
      ? 'account'
      : 'about';
  PublicPanelWidths? panels;
  // ignore: raft_lints/avoid_imperative_notice_state -- Anonymous rail prompt (Web keeps it sticky): shown only while the visitor is signed out.
  bool selectionNotice = false;
  final menu = RaftMenuController();

  final timelineScroll = ScrollController(), threadScroll = ScrollController();

  String? threadChannelId, threadParentId;
  List<PublicServerMessage> threadMessages = [];
  bool threadLoading = false, threadHasOlder = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Thread panel error: cleared when a thread is opened (it replaces the thread body, as in Web).
  String threadError = '';
  int threadRequest = 0;

  // ignore: raft_lints/avoid_imperative_notice_state -- Community-join failure banner: cleared when a join starts and when the server (slug/client) reloads.
  String joinError = '';

  String get base => '/public/servers/${Uri.encodeComponent(widget.slug)}';
  String tr(String s) => raftText(context, s);

  @override
  void initState() {
    super.initState();
    menu.addListener(menuChanged);
    setUpTranslations();
    unawaited(loadServer());
  }

  void setUpTranslations() {
    final workspace = widget.account?.settings?.controller;
    if (workspace != null) {
      translations = workspace.services.translations;
    } else {
      ownsTranslations = true;
      if (widget.account == null) {
        localPrefs = PublicLocalPreferences()
          ..addListener(() => translations?.publicPreferencesChanged());
        unawaited(localPrefs!.load());
      }
      translations = MessageTranslationStore(
        PublicTranslationAuthority(widget.client),
      );
    }
    translations!.addListener(panelsChanged);
  }

  bool get translationEnabled => server?['translationEnabled'] == true;

  Map<String, dynamic>? get _selectedChannel =>
      channels.where((c) => c['id'] == selectedId).firstOrNull;

  void bindTranslation(Map<String, dynamic> data) {
    final id = server?['id'];
    if (id is! String) return;
    translations?.usePublicServer(
      PublicTranslationScope(
        serverId: id,
        slug: widget.slug,
        enabled: translationEnabled,
        available: data['translationAvailable'] == true,
        preferences: localPrefs == null ? null : () => localPrefs!.json,
      ),
    );
  }

  @override
  void didUpdateWidget(PublicServerView old) {
    super.didUpdateWidget(old);
    if (old.slug != widget.slug || old.client != widget.client) {
      unawaited(loadServer());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    panels ??= PublicPanelWidths(viewport: MediaQuery.sizeOf(context).width)
      ..addListener(panelsChanged)
      ..load();
  }

  void panelsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    menu.removeListener(menuChanged);
    menu.dispose();
    translations?.removeListener(panelsChanged);
    if (ownsTranslations) {
      translations?.dispose();
    } else {
      translations?.clearPublicServer();
    }
    localPrefs?.dispose();
    localDisplayLanguage?.dispose();
    panels?.dispose();
    timelineScroll.dispose();
    threadScroll.dispose();
    super.dispose();
  }

  void menuChanged() {
    if (menu.isOpen && !authenticated) {
      menu.close();
      setState(() => selectionNotice = true);
    }
  }

  void applyServer(Map<String, dynamic> data, {bool revalidating = false}) {
    final list = managementRows(data['channels']);
    final linked = list
        .where((c) => c['id'] == widget.initialChannelId)
        .firstOrNull;
    final keep = revalidating && list.any((c) => c['id'] == selectedId)
        ? selectedId
        : null;
    server = managementMap(data['server']);
    channels = list;
    bindTranslation(data);
    final next = keep ?? '${(linked ?? list.firstOrNull)?['id'] ?? ''}';
    selectedId = next.isEmpty ? null : next;
    if (keep == null) {
      final seen = selectedId == null
          ? null
          : PublicServerMemory.messages(memoryKey, 'channel:$selectedId');
      messages = [...?seen];
      hasOlder = seen != null && seen.length == 50;
    }
  }

  String get memoryKey => PublicServerMemory.key(widget.client, widget.slug);

  Future<void> loadServer() async {
    final request = ++serverRequest;
    final key = memoryKey;
    final seen = PublicServerMemory.server(key);
    setState(() {
      server = null;
      channels = [];
      selectedId = null;
      messages = [];
      loadingMessages = false;
      hasOlder = false;
      error = '';
      joinError = '';
      threadChannelId = null;
      if (seen != null) applyServer(seen);
    });
    if (seen != null) unawaited(loadMessages());
    try {
      final data = managementMap(await widget.client.get(base));
      if (!mounted || request != serverRequest) return;
      PublicServerMemory.rememberServer(key, data);
      final reading = selectedId;
      setState(() => applyServer(data, revalidating: seen != null));
      if (seen == null || selectedId != reading) unawaited(loadMessages());
    } on RaftApiException catch (e) {
      if (!mounted || request != serverRequest) return;
      if (e.status == 404) {
        PublicServerMemory.forget(key);
        widget.onUnavailable();
        return;
      }
      if (seen != null) return;
      setState(
        () => error = tr(
          userErrorText(
            e,
            fallback: 'Failed to load this public server',
            where: 'public server',
          ),
        ),
      );
    } catch (_) {
      if (mounted && request == serverRequest && seen == null) {
        setState(() => error = tr('Failed to load this public server'));
      }
    }
  }

  Future<List<PublicServerMessage>> _fetchPublicMessages(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    final data = managementMap(await widget.client.get(path, query: query));
    return managementRows(data['messages'])
        .map(PublicServerMessage.fromJson)
        .toList();
  }

  String _publicFailure(Object e, String fallback, String where) => tr(
    userErrorText(
      e,
      fallback: fallback,
      statusText: const {404: 'This server or channel is no longer public.'},
      where: where,
    ),
  );

  String messageFailure(Object e) =>
      _publicFailure(e, 'Failed to load public messages', 'public messages');

  String threadFailure(Object e) =>
      _publicFailure(e, "Couldn't load this thread", 'public thread');

  Future<void> _fetchChannelPage({String? beforeMessageId}) async {
    final id = selectedId;
    if (id == null) return;
    final older = beforeMessageId != null;
    final request = older ? messageRequest : ++messageRequest;
    setState(() {
      loadingMessages = true;
      error = '';
    });
    try {
      final rows = await _fetchPublicMessages(
        '$base/channels/$id/messages',
        query: older ? {'beforeMessageId': beforeMessageId} : null,
      );
      if (!mounted || (older ? selectedId != id : request != messageRequest)) {
        return;
      }
      if (!older) {
        PublicServerMemory.rememberMessages(memoryKey, 'channel:$id', rows);
      }
      setState(() {
        loadingMessages = false;
        messages = older ? [...rows, ...messages] : rows;
        hasOlder = rows.length == 50;
      });
    } catch (e) {
      if (mounted && (older || request == messageRequest)) {
        setState(() {
          loadingMessages = false;
          error = messageFailure(e);
        });
      }
    }
  }

  Future<void> loadMessages() => _fetchChannelPage();

  Future<void> loadOlder() {
    if (selectedId == null ||
        messages.isEmpty ||
        loadingMessages ||
        !hasOlder) {
      return Future.value();
    }
    return _fetchChannelPage(beforeMessageId: messages.first.id);
  }

  void selectChannel(String id) {
    if (id == selectedId && !settings) {
      if (!phoneChannel) setState(() => phoneChannel = true);
      return;
    }
    final seen = PublicServerMemory.messages(memoryKey, 'channel:$id');
    setState(() {
      selectedId = id;
      messages = [...?seen];
      hasOlder = seen != null && seen.length == 50;
      threadChannelId = null;
      settings = false;
      phoneChannel = true;
    });
    unawaited(loadMessages());
  }

  Future<void> _fetchThreadPage(
    String id,
    int request, {
    String? beforeMessageId,
  }) async {
    final older = beforeMessageId != null;
    try {
      final rows = await _fetchPublicMessages(
        '$base/threads/${Uri.encodeComponent(id)}/messages',
        query: {'limit': 50, if (older) 'beforeMessageId': beforeMessageId},
      );
      if (!mounted || request != threadRequest) return;
      if (!older) {
        PublicServerMemory.rememberMessages(memoryKey, 'thread:$id', rows);
      }
      setState(() {
        threadMessages = older ? [...rows, ...threadMessages] : rows;
        threadHasOlder = rows.length == 50;
      });
    } catch (e) {
      if (mounted && request == threadRequest) {
        setState(() => threadError = threadFailure(e));
      }
    } finally {
      if (mounted && request == threadRequest) {
        setState(() => threadLoading = false);
      }
    }
  }

  Future<void> openThread(PublicServerMessage parent) async {
    final id = parent.threadId;
    if (id == null) return;
    final request = ++threadRequest;
    final seen = PublicServerMemory.messages(memoryKey, 'thread:$id');
    setState(() {
      threadChannelId = id;
      threadParentId = parent.id;
      threadMessages = [...?seen];
      threadError = '';
      threadHasOlder = seen != null && seen.length == 50;
      threadLoading = true;
    });
    await _fetchThreadPage(id, request);
  }

  Future<void> loadOlderThread() async {
    final id = threadChannelId;
    if (id == null || threadLoading || threadMessages.isEmpty) return;
    final request = threadRequest;
    setState(() => threadLoading = true);
    await _fetchThreadPage(
      id,
      request,
      beforeMessageId: threadMessages.first.id,
    );
  }

  void closeThread() {
    threadRequest++;
    setState(() => threadChannelId = null);
  }

  void showChannelList() {
    threadRequest++;
    setState(() {
      phoneChannel = false;
      threadChannelId = null;
    });
  }

  SourceTimeFormatter get timeFormatter {
    final user = authenticated ? widget.client.user : null;
    return SourceTimeFormatter(
      locale: Localizations.localeOf(context).toLanguageTag(),
      preferredTimezone:
          user?.string('preferredTimezone') ?? user?.string('timezone'),
      preferredTimeFormat: sourceTimeFormatPreference(
        user?.string('preferredTimeFormat') ?? user?.string('timeFormat'),
      ),
      systemTimeFormat: MediaQuery.alwaysUse24HourFormatOf(context)
          ? SourceTimeFormat.twentyFourHour
          : null,
      todayLabel: tr('Today'),
      yesterdayLabel: tr('Yesterday'),
    );
  }

  List<RaftTextReference> get channelReferences => [
    for (final c in channels)
      RaftTextReference(
        text: '#${c['name']}',
        href: Uri(
          scheme: 'raft-ref',
          host: 'channel',
          pathSegments: ['${c['id']}'],
        ).toString(),
        identityBacked: true,
      ),
  ];

  List<RaftTextReference> mentionReferences(PublicServerMessage m) => [
    for (final mention in m.mentions)
      RaftTextReference(
        text: '@${mention.name}',
        href: Uri(
          scheme: 'raft-ref',
          host: 'mention',
          pathSegments: [mention.type, mention.key],
        ).toString(),
        identityBacked: true,
      ),
  ];

  PublicAttachmentUrls get attachmentUrls => PublicAttachmentUrls(
    api: '${widget.client.origin}/api',
    slug: widget.slug,
  );

  Widget? inlineReplies(PublicServerMessage m, VoidCallback? onOpen) {
    if (m.threadId == null || m.replyCount <= 0 || m.latestReplies.isEmpty) {
      return null;
    }
    final formatter = timeFormatter;
    final count = raftFormat(
      context,
      m.replyCount == 1 ? '{count} reply' : '{count} replies',
      {'count': m.replyCount},
    );
    return RaftInlineThreadSurface(
      key: ValueKey('public-inline-thread-${m.id}'),
      replies: [
        for (final r in m.latestReplies)
          RaftInlineReply(
            id: r.messageId,
            author: r.senderName,
            preview: r.preview,
            senderType: r.senderType,
            timestamp: formatter.messageTime(r.createdAt),
            avatar: avatarOf(
              author: r.senderName,
              senderType: r.senderType,
              avatarUrl: r.senderAvatarUrl,
              senderKey:
                  'public:${r.senderType}:${r.senderName}:${r.senderAvatarUrl ?? ''}',
              avatarContext: RaftMountedAvatarContext.compactList,
            ),
          ),
      ],
      replyCount: m.replyCount,
      semanticLabel: count,
      summary: Text(count),
      onOpen: onOpen,
    );
  }

  void openReference(String href) {
    final uri = Uri.tryParse(href);
    if (uri != null &&
        uri.scheme == 'raft-ref' &&
        uri.host == 'channel' &&
        uri.pathSegments.length == 1) {
      selectChannel(uri.pathSegments.single);
      return;
    }
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
      unawaited(managementLaunch(href));
    } else if (uri != null && isAllowedCustomProtocol(uri)) {
      unawaited(openMessageLink(context, href));
    }
  }

  Widget avatar(PublicServerMessage m) => avatarOf(
    author: m.author,
    senderType: m.senderType,
    avatarUrl: m.avatarUrl,
    senderKey: m.senderKey,
  );

  Widget avatarOf({
    required String author,
    required String senderType,
    required String? avatarUrl,
    required String senderKey,
    RaftMountedAvatarContext avatarContext =
        RaftMountedAvatarContext.panelHeader,
  }) {
    final source = projectSenderAvatar(
      origin: widget.client.origin,
      senderId: senderKey,
      senderType: senderType,
      agents: const [],
      members: const [],
      carriedAvatarUrl: avatarUrl,
    );
    final (kind, identity, contentKind) = switch (source.kind) {
      'agent' => (
        RaftAvatarKind.agent,
        RaftMountedAvatarIdentity.agent,
        RaftAvatarContentKind.agent,
      ),
      'app' => (
        RaftAvatarKind.app,
        RaftMountedAvatarIdentity.app,
        RaftAvatarContentKind.app,
      ),
      _ => (
        RaftAvatarKind.human,
        RaftMountedAvatarIdentity.human,
        RaftAvatarContentKind.human,
      ),
    };
    return RaftAvatar(
      name: author,
      kind: kind,
      mountedContext: avatarContext,
      presence: kind == RaftAvatarKind.agent
          ? const RaftAvatarPresence(activity: RaftAvatarActivity.offline)
          : null,
      content: RaftAvatarContent(
        name: author,
        kind: contentKind,
        uploadedUrl: source.uploadedUrl,
        pixelKey: source.pixelKey,
        fallback: RaftMountedAvatarFallback(
          avatarContext: avatarContext,
          identity: identity,
        ),
      ),
    );
  }

  Widget row(
    PublicServerMessage m, {
    bool thread = false,
    bool parent = false,
    VoidCallback? onThread,
  }) {
    assert(
      parent ||
          thread ||
          m.threadId == null ||
          m.replyCount <= 0 ||
          onThread != null,
      'public row ${m.id} has replies but no onThread',
    );
    final formatter = timeFormatter;
    if (m.messageType == 'system') {
      return RaftSystemMessage(
        key: ValueKey('public-message-${m.id}'),
        content: m.content,
        timestamp: m.createdAt == null
            ? ''
            : formatter.messageTime(m.createdAt),
      );
    }
    final store = translations;
    final row = RaftMessage({
      'id': m.id,
      'channelId': thread ? '$threadChannelId' : '$selectedId',
      'content': m.content,
      'senderType': m.senderType,
      'messageType': m.messageType,
    });
    final translation =
        store?.present(row) ?? MessageTranslationPresentation.none;
    if (store != null && translation.needsRequest) store.want(row);
    Widget text(String content) => RaftMessageBody(
      mountedMessage: true,
      messagePipeline: true,
      content: content,
      references: [...channelReferences, ...mentionReferences(m)],
      onLink: openReference,
    );
    final preview = !parent && !thread ? inlineReplies(m, onThread) : null;
    return RaftMessageTile(
      key: ValueKey('public-message-${m.id}'),
      rowContext: thread
          ? RaftMessageRowContext.thread
          : RaftMessageRowContext.main,
      author: m.author,
      avatar: avatar(m),
      subtitle: m.description,
      content: translation.translatedContent ?? m.content,
      translation: store == null
          ? null
          : publicTranslationStatus(context, store, row, translation),
      body: translation.skeleton
          ? RaftMessageTranslationSkeleton(
              key: ValueKey('message-translation-placeholder-${m.id}'),
            )
          : !translation.bilingual
          ? text(translation.translatedContent ?? m.content)
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                text(translation.translatedContent!),
                RaftMessageTranslationOriginal(
                  key: ValueKey(
                    'message-translation-bilingual-original-${m.id}',
                  ),
                  label: tr('Original'),
                  child: text(m.content),
                ),
              ],
            ),
      attachments: [
        for (final a in m.attachments)
          {'id': a.id, 'filename': a.filename, 'mimeType': a.mimeType},
      ],
      attachmentGallery: m.attachments.isEmpty
          ? null
          : PublicAttachments(attachments: m.attachments, urls: attachmentUrls),
      reactions: [for (final r in m.reactions) r.toRow()],
      threadPreview: preview,
      timestamp: m.createdAt == null ? '' : formatter.messageTime(m.createdAt),
      threadRepliesBadge:
          !parent &&
              !thread &&
              m.threadId != null &&
              m.replyCount > 0 &&
              preview == null
          ? RaftThreadRepliesBadge(
              key: ValueKey('public-thread-open-${m.id}'),
              replyCount: m.replyCount,
              onPressed: onThread,
            )
          : null,
    );
  }

  Widget? get threadPanel {
    final id = threadChannelId;
    if (id == null) return null;
    final parent = messages.where((m) => m.id == threadParentId).firstOrNull;
    if (parent == null) return null;
    final channel = _selectedChannel;
    final wide = MediaQuery.sizeOf(context).width >= 1024;
    return RaftBackDismiss(
      onDismiss: closeThread,
      child: RaftDismissScope(
        onDismiss: closeThread,
        child: RaftPublicThreadPanel(
          title: tr('Thread'),
          channelContext: raftFormat(context, '— #{name}', {
            'name': channel?['name'],
          }),
          closeLabel: tr('Close Thread'),
          onClose: closeThread,
          showClose: wide || RaftInteraction.of(context).pointer,
          parent: row(parent, parent: true),
          replies: [for (final m in threadMessages) row(m, thread: true)],
          loading: threadLoading,
          error: threadError.isEmpty ? null : threadError,
          emptyTitle: tr('No replies yet'),
          scrollController: threadScroll,
          onLoadOlder: threadHasOlder ? loadOlderThread : null,
        ),
      ),
    );
  }

  Widget channelPanel({VoidCallback? onBack}) {
    final channel = _selectedChannel;
    if (channel == null) {
      return RaftPublicEmptyMessage(
        'No public channels yet',
        hint: false,
        glyph: RaftGlyph.hash,
      );
    }
    final description = channel['description'] as String?;
    return RaftPublicConversationSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RaftPublicChannelHeader(
            name: '${channel['name']}',
            description: description ?? '',
            onBack: onBack,
            backLabel: tr('Back to channels'),
          ),
          if (error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(RaftSpace.x3),
              child: RaftErrorBanner(error),
            ),
          Expanded(
            child: messages.isEmpty
                ? loadingMessages
                      ? const RaftPublicLoadingSpinner(label: 'Loading…')
                      : RaftPublicEmptyMessage(
                          'No messages yet',
                          glyph: RaftGlyph.messageSquare,
                        )
                : RaftPublicAutoLoadOlder(
                    reverse: true,
                    controller: timelineScroll,
                    enabled: hasOlder && !loadingMessages,
                    onLoadOlder: loadOlder,
                    child: SingleChildScrollView(
                      key: const ValueKey('public-server-message-timeline'),
                      controller: timelineScroll,
                      reverse: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final m in messages)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: RaftSpace.x3,
                              ),
                              child: RaftPublicMessageRow(
                                child: row(m, onThread: () => openThread(m)),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget about(BuildContext context) {
    final api = widget.client.origin;
    final web = ContentLinks.originFor(api);
    return RaftSettingsAbout(
      version: (widget.appVersion ?? '').isEmpty
          ? 'development'
          : widget.appVersion!,
      mobileApp: RaftAboutMobileApp(
        onAndroid: () => unawaited(
          managementLaunch('$api/api/mobile-download?platform=android'),
        ),
        onIos: () => unawaited(
          managementLaunch('$api/api/mobile-download?platform=ios'),
        ),
        qrUrl: '${web.origin}/download',
      ),
    );
  }

  bool joiningCommunity = false;

  Future<void> openCommunity() async {
    final account = widget.account;
    final settings = account?.settings;
    if (account == null || joiningCommunity) return;
    RaftRecord? community(Iterable<RaftRecord> servers) => servers
        .where((s) => s.string('slug') == communityServerSlug)
        .firstOrNull;
    setState(() {
      joiningCommunity = true;
      joinError = '';
    });
    try {
      var joined = community(account.servers);
      if (joined == null) {
        final accepted = await joinCommunity(
          () => context,
          widget.client,
          communityServerSlug,
        );
        if (!accepted || !mounted) return;
        if (settings == null ||
            !await settings.controller.loadServerDirectory()) {
          throw const RaftApiException('The server list is unavailable.');
        }
        joined = community(settings.controller.servers);
        if (joined == null) {
          throw const RaftApiException(
            "Joined community server but it's missing from the list",
          );
        }
      }
      if (mounted) account.onSelect(joined);
    } catch (e) {
      if (mounted) {
        setState(
          () => joinError = tr(
            userErrorText(
              e,
              fallback: 'Failed to join community server',
              where: 'community from help',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => joiningCommunity = false);
    }
  }

  void openSettingsTab(String tab) => setState(() {
    settingsTab = tab;
    settings = true;
  });

  bool get sideBySide => raftBreakpointWidth(context) >= 640;

  Widget settingsSurface(Widget banner) {
    final widths = panels;
    return PublicServerSettings(
      tab: settingsTab,
      onTab: (tab) => setState(() => settingsTab = tab),
      about: about,
      documentationUrl: widget.documentationUrl,
      onBack: widget.onUnavailable,
      account: widget.account?.settings,
      appearance: widget.appearance,
      onAppearance: widget.onAppearance,
      displayLanguage: displayLanguage,
      translationEnabled: translationEnabled,
      localPreferences: localPrefs,
      translations: translations,
      banner: banner,
      sidebarWidth: sideBySide ? widths?.settingsSidebar : null,
      onSidebarResize: widths?.setSettingsSidebar,
      onSidebarResizeEnd: () =>
          unawaited(widths?.persist(PublicPanelWidths.settingsSidebarKey)),
    );
  }

  Widget rail() {
    final name = '${server?['name'] ?? widget.slug}';
    final account = widget.account;
    return RaftPublicRail(
      chatLabel: tr('Chat'),
      settingsLabel: tr('Settings'),
      chatSelected: !settings,
      settingsSelected: settings,
      onChat: () => setState(() => settings = false),
      onSettings: () => setState(() => settings = true),
      header: RaftServerSwitcher(
        controller: menu,
        workspaceName: name,
        label: tr('Switch Server'),
        workspaceAvatarUrl: raftPublicAvatarUrl(
          widget.client.origin,
          server?['avatarUrl'] as String?,
        ),
        rows: [
          if (account != null)
            for (final s in account.servers)
              RaftServerMenuRow(
                id: s.id,
                name: s.name,
                slug: s.string('slug'),
                avatarUrl: s.json['avatarUrl'] as String?,
                onSelected: () => account.onSelect(s),
              ),
        ],
        actions: const [],
      ),
      help: account == null
          ? null
          : RaftWorkspaceHelpMenu(
              key: const ValueKey('public-rail-help'),
              label: tr('Help'),
              heading: tr('Help & resources'),
              entries: [
                RaftMenuEntry(
                  label: tr('Raft documentation'),
                  leading: const RaftIcon(RaftGlyph.bookOpenText, size: 14),
                  trailing: const RaftIcon(RaftGlyph.arrowUpRight, size: 14),
                  onPressed: () =>
                      unawaited(managementLaunch(widget.documentationUrl)),
                ),
                RaftMenuEntry(
                  label: tr('Get the app'),
                  glyph: RaftGlyph.download,
                  onPressed: () => openSettingsTab('about'),
                ),
                if (account.settings != null)
                  RaftMenuEntry(
                    label: tr('Feedback'),
                    glyph: RaftGlyph.messageSquare,
                    onPressed: () => openSettingsTab('feedback'),
                  ),
                communityHelpEntry(
                  context,
                  apiOrigin: widget.client.origin,
                  joining: joiningCommunity,
                  join: () => unawaited(openCommunity()),
                ),
              ],
            ),
    );
  }

  Widget _resizeHandle({
    required ValueKey<String> handleKey,
    required String label,
    required double value,
    required ValueChanged<double> onChanged,
    required String persistKey,
    required PublicPanelWidths widths,
    bool reversed = false,
    VoidCallback? onChangeStart,
  }) {
    final offset = value - RaftPanelResizeHandle.hitExtent / 2;
    return Positioned(
      left: reversed ? null : offset,
      right: reversed ? offset : null,
      top: 0,
      bottom: 0,
      width: RaftPanelResizeHandle.hitExtent,
      child: RaftPanelResizeHandle(
        key: handleKey,
        label: tr(label),
        value: value,
        reversed: reversed,
        hairline: true,
        onChangeStart: onChangeStart,
        onChanged: onChanged,
        onChangeEnd: () => unawaited(widths.persist(persistKey)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (server == null && error.isEmpty) {
      return RaftPublicServerLoading(label: tr('Loading server…'));
    }
    final name = '${server?['name'] ?? widget.slug}';
    final band = raftBreakpointWidth(context);
    final thread = settings ? null : threadPanel;
    final message = authenticated
        ? "{server} is view only. You can read its public channels, but can't send messages here."
        : '{server} is view only. Create a Raft account to build a server of your own.';
    final actions = authenticated
        ? const <Widget>[]
        : [
            RaftPublicActionButton(
              label: tr('Sign in'),
              glyph: RaftGlyph.logIn,
              accent: false,
              onPressed: widget.onSignIn,
            ),
            RaftPublicActionButton(
              label: tr('Create account'),
              glyph: RaftGlyph.userPlus,
              accent: true,
              onPressed: widget.onRegister,
            ),
          ];
    final widths = panels;
    final sm = band >= 640;
    final bottom = RaftPublicBottomBanner(
      message: raftFormat(context, message, {'server': name}),
      actions: actions,
    );
    final phoneList = !sm && !phoneChannel;
    final sidebar = RaftPublicChannelSidebar(
      serverName: name,
      channels: [
        for (final c in channels)
          RaftPublicServerChannel(id: '${c['id']}', name: '${c['name']}'),
      ],
      selectedId: selectedId,
      onSelect: selectChannel,
      label: tr('Public channels'),
      width: widths?.channelSidebar,
      fill: phoneList,
    );
    final main = RaftPublicSurface(
      child: channelPanel(onBack: sm ? null : showChannelList),
    );
    final Widget columns;
    if (settings) {
      columns = settingsSurface(bottom);
    } else if (!sm) {
      columns = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [phoneList ? sidebar : main, ?thread],
            ),
          ),
          bottom,
        ],
      );
    } else {
      columns = Stack(
        fit: StackFit.expand,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              sidebar,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: main),
                              if (thread != null)
                                RaftPublicThreadColumn(
                                  width: widths?.thread,
                                  child: thread,
                                ),
                            ],
                          ),
                          if (widths != null && thread != null)
                            _resizeHandle(
                              handleKey: const ValueKey(
                                'public-server-thread-panel-resize-handle',
                              ),
                              label: 'Resize thread',
                              value: widths.thread,
                              reversed: true,
                              widths: widths,
                              persistKey: PublicPanelWidths.threadKey,
                              onChangeStart: () => widths.beginThreadResize(
                                MediaQuery.sizeOf(context).width,
                              ),
                              onChanged: widths.setThread,
                            ),
                        ],
                      ),
                    ),
                    bottom,
                  ],
                ),
              ),
            ],
          ),
          if (widths != null)
            _resizeHandle(
              handleKey: const ValueKey(
                'public-server-channel-sidebar-resize-handle',
              ),
              label: 'Resize sidebar',
              value: widths.channelSidebar,
              widths: widths,
              persistKey: PublicPanelWidths.channelSidebarKey,
              onChanged: widths.setChannelSidebar,
            ),
        ],
      );
    }
    return PopScope(
      canPop: sm || settings || !phoneChannel || thread != null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) showChannelList();
      },
      child: RaftPublicServerLayout(
        rail: band >= 768 && server != null ? rail() : null,
        columns: columns,
        overlays: [
          if (selectionNotice && !authenticated)
            RaftPublicFloatingBanner(
              key: const ValueKey('public-server-selection-notice'),
              top: true,
              message: tr(
                'You are viewing public channels without signing in. Sign in or create an account to continue in Raft.',
              ),
              action: RaftSettingsRecipeButton(
                label: tr('Sign in'),
                size: RaftButtonRecipeSize.xs,
                onPressed: widget.onSignIn,
              ),
            ),
          if (joinError.isNotEmpty)
            RaftPublicFloatingBanner(
              key: const ValueKey('public-server-join-error'),
              top: false,
              warning: true,
              message: joinError,
            ),
        ],
      ),
    );
  }
}
