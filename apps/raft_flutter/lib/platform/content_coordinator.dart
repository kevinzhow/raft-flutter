import 'dart:async';
import 'dart:convert';
import 'dart:io' show stderr;

import 'package:flutter/widgets.dart'
    show AppLifecycleState, Offset, WidgetsBinding, WidgetsBindingObserver;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/gestures.dart'
    show
        GestureBinding,
        PointerDownEvent,
        PointerEvent,
        PointerPanZoomUpdateEvent,
        PointerScrollEvent;
import 'package:flutter/services.dart';

import 'package:app_links/app_links.dart';
import 'package:raft_client/raft_client.dart';

import '../data/activity_attention.dart';
import '../data/message_link_landing.dart';
import '../data/notification_settings_store.dart';
import '../data/workspace_controller.dart';
import '../data/raft_location.dart';
import '../data/raft_navigation_history.dart';
import '../data/task_conversation_thread.dart' show authorizeTaskConversation;
import '../features/data_export_link.dart'
    show dataExportAddress, isDataExportLink;
import '../features/invite_accept_view.dart';
import '../features/workspace_history_controls.dart' show visitWorkspaceHistory;
import 'app_window.dart';
import 'live_session_recovery.dart';
import 'content_target.dart';
import 'bubble_avatar.dart';
import 'conversation_bubbles.dart';
import 'content_links.dart';
import 'raft_app_links.dart';
import 'native_notifications.dart';
import 'background_inbox.dart';
import 'background_notifications.dart';
import 'desktop_object_windows.dart';
import 'desktop_server_notifications.dart';
import 'notification_localization.dart';
import 'presence_report.dart';
import 'macos_dock_unread.dart';
import 'notification_reconciler.dart';
import 'native_passkey_step_up.dart' show isNativePasskeyStepUpCallback;
import 'native_sharing.dart';
import 'stay_online.dart';
import 'windows_tray.dart';

/// How far opening a link or notification is: [waiting] for the server, with
/// nothing on the screen yet (a task's comments), or [shown] already.
enum ContentOpening { waiting, shown }

/// Binds platform links and notification clicks to the currently signed-in
/// principal. Every navigation rechecks server membership and visible context.
class NativeContentCoordinator with WidgetsBindingObserver {
  NativeContentCoordinator({
    NativeNotificationService? notifications,
    this.links,
    this.systemWakes,
    this.onIncomingShare,
    MacOSDockUnread? dockUnread,
    WindowsTray? tray,
    StayOnline? stayOnline,
    this.appLinks = RaftAppLinks.enabled,
    this.ownsSystemIntegration = true,
  }) : _providedTray = tray,
       stayOnline = stayOnline ?? StayOnline.instance,
       _providedDockUnread = dockUnread,
       notifications =
           notifications ??
           NativeNotificationService(
             ownsSystemIntegration: ownsSystemIntegration,
           );
  final NativeNotificationService notifications;

  /// This build accepts allowlisted HTTPS entries; OS association is separate.
  final bool appLinks;
  final bool ownsSystemIntegration;
  final MacOSDockUnread? _providedDockUnread;

  /// Android: keeps the live socket receiving after the app leaves the screen.
  final StayOnline stayOnline;
  final WindowsTray? _providedTray;
  late final tray =
      _providedTray ?? WindowsTray(platform: notifications.platform);
  late final dockUnread =
      _providedDockUnread ?? MacOSDockUnread(platform: notifications.platform);

  /// Keeps the shade equal to the Activity unread state (cancel on read,
  /// counts, Android backlog); see [NotificationReconciler].
  late final reconciler = NotificationReconciler(
    notifications: notifications,
    accountUnread: dockUnread.counts,
  );
  final Stream<Uri>? links;
  final Stream<void>? systemWakes;
  void Function()? onIncomingShare;

  /// Opens an app location, on whichever of the account's servers it names
  /// (the root's own route handling): the data export email's settings page.
  Future<void> Function(Uri location)? onOpenLocation;
  final background = BackgroundNotificationScheduler();

  /// Raft Desktop's only notification source: the server's
  /// `notification:desktop` stream (Web desktopNotificationConsumer).
  DesktopServerNotifications? desktop;

  /// `presence:activity` for this device (Web presenceReport.ts).
  late final presence = PresenceReporter(mobile: !_isDesktop);
  bool _inputHooked = false;
  bool? _appForeground;

  bool get _isDesktop => const {
    TargetPlatform.macOS,
    TargetPlatform.windows,
    TargetPlatform.linux,
  }.contains(notifications.platform);

  /// Whether the app is active.
  ///
  /// Unknown mobile state preserves foreground read receipts. Desktop startup
  /// resolves native activation, defaulting to background if unavailable.
  /// The root also checks workspace visibility, such as the server chooser.
  bool get appForeground => _appForeground ?? !_isDesktop;
  void Function()? onForegroundChanged;
  WorkspaceController? _workspace;
  LiveSessionRecovery? _liveRecovery;
  StreamSubscription<Uri>? _linkSubscription;
  StreamSubscription<RaftEvent>? _events;
  String? _scope;
  int _epoch = 0, _navigation = 0;
  ContentOpening? _opening;
  bool _closed = false;
  bool _workspaceBindingResolved = false;
  Uri? _pendingLink;
  Uri? _pendingPrivateAppInvite;
  Future<void> Function(Uri)? _onPrivateAppInvite;

  /// The root owns invite presentation and active-coordinator validation. One
  /// bounded entry can arrive before it attaches, including a signed-out launch.
  set onPrivateAppInvite(Future<void> Function(Uri)? handler) {
    if (_closed) return;
    _onPrivateAppInvite = handler;
    final pending = _pendingPrivateAppInvite;
    if (handler != null && pending != null) {
      _pendingPrivateAppInvite = null;
      unawaited(
        Future<void>.sync(() => handler(pending)).catchError((Object _) {}),
      );
    }
  }

  /// The content link kept until the account is restored.
  @visibleForTesting
  Uri? get pendingLink => _pendingLink;
  String? _pendingTap;
  bool _pendingTapInitial = false;
  final Set<String> _delivered = {};
  final Set<String> _inFlight = {};

  Future<void> init({List<String> initialArguments = const []}) async {
    _appForeground = WidgetsBinding.instance.lifecycleState == null
        ? null
        : WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    // Each desktop engine has an independent session, even though only the
    // primary window owns notifications and presence.
    _liveRecovery = LiveSessionRecovery(systemWakes: systemWakes)
      ..bind(_workspace);
    if (!ownsSystemIntegration) {
      if (_isDesktop) _hookInput();
      await _resolveInitialForeground();
      return;
    }
    tray.onHidden = () {
      _liveRecovery?.noteHidden();
      _setAppForeground(false);
    };
    await tray.initialize(notifications.localize);
    if (_closed) return;
    unawaited((stayOnline..localize = (s) => notifications.localize(s)).init());
    dockUnread.bind(_workspace);
    reconciler.bind(_workspace);
    notifications.onTap = _tap;
    if (bubbles.onAndroid) {
      await bubbles.init();
      if (_closed) return;
      bubbles
        ..onOpened = _bubbleOpened
        ..onClosed = _bubbleClosed
        ..art = _bubbleArt;
      if (bubbles.open case final open?) _bubbleOpened(open.payload);
    }
    // Desktop startup waits for native activation; unknown mobile lifecycle
    // retains the workspace visibility fallback for incoming notifications.
    notifications.deliveryAllowed = () =>
        !_closed &&
        (!_isDesktop || _appForeground != null) &&
        // An open bubble shows one conversation; [_attending] knows which.
        (bubbles.open != null ||
            !(_appForeground ?? _workspace?.foreground ?? true));
    notifications.addListener(_notificationSettingsChanged);
    if (_isDesktop) {
      desktop = DesktopServerNotifications(notifications: notifications);
      _bindDesktop(_workspace);
      presence.setAckAlerts(true);
      _hookInput();
    }
    presence
      ..setAttended(appForeground)
      ..bind(_workspace?.client);
    unawaited(background.initialize().catchError((Object _) {}));
    _linkSubscription = (links ?? AppLinks().uriLinkStream).listen(
      receiveLink,
      onError: (_) {},
    );
    await _resolveInitialForeground();
    if (_closed) return;
    await notifications.initialize();
    for (final argument in initialArguments) {
      final uri = Uri.tryParse(argument);
      if (uri != null) receiveLink(uri);
    }
    if (notifications.platform == TargetPlatform.windows &&
        initialArguments.contains('--windows-notification-test')) {
      await notifications.test();
    }
    if (notifications.platform == TargetPlatform.linux &&
        initialArguments.contains('--linux-notification-test')) {
      _linuxProbe = true;
      stderr.writeln(
        'raft-probe lifecycle=${WidgetsBinding.instance.lifecycleState}',
      );
      await notifications.bind('linux-notification-test');
      await notifications.test();
      await _linuxProbeSend();
    }
  }

  /// Manual check on a notification server (docs/linux-desktop.md): with
  /// `--linux-notification-test` the app posts a test alert at start, then
  /// tries the same message alerts on every focus change. They go through
  /// the production delivery gate, so only an unfocused window shows them.
  bool _linuxProbe = false;
  Future<void> _linuxProbeSend() async {
    await notifications.bind('linux-notification-test');
    const base = 'raft://v1/servers/s1';
    for (final (title, body, uri) in const [
      (
        '#general',
        'Ada: first <b>message</b> & more',
        '$base/channels/c1/messages/m1',
      ),
      ('#general', 'Ada: second message', '$base/channels/c1/messages/m2'),
      ('#random', 'Bo: other channel', '$base/channels/c2/messages/m3'),
      ('Cy', 'direct message', '$base/dms/d1/messages/m4'),
    ]) {
      await notifications.show(
        title: title,
        body: body,
        payload: jsonEncode({
          'origin': 'https://example.test',
          'principal': 'u1',
          'serverId': 's1',
          'uri': uri,
        }),
      );
    }
  }

  void bindAccount(RaftClient? client) {
    if (!ownsSystemIntegration) return;
    final previous = dockUnread.counts.notificationAccount;
    dockUnread.bindAccount(client);
    stayOnline.bindAccount(client);
    if (previous != null && previous != dockUnread.counts.notificationAccount) {
      unawaited(notifications.bindAuthenticatedWorkspace(null));
      unawaited(bubbles.forget());
    }
  }

  void retireAccount() {
    bindWorkspace(null);
    bindAccount(null);
    if (ownsSystemIntegration) {
      unawaited(notifications.bindAuthenticatedWorkspace(null));
      unawaited(bubbles.forget());
    }
  }

  /// What the last [bindWorkspace] opened by itself, in the same turn: the
  /// notification or link that waited for the workspace. Null when nothing did.
  /// While it is [ContentOpening.waiting] the last place may show, but not be
  /// opened with [navigate] (a place with `?msg=`): that would cancel it.
  ContentOpening? openedByBinding;

  void bindWorkspace(WorkspaceController? workspace) {
    _workspaceBindingResolved = true;
    openedByBinding = null;
    if (identical(workspace, _workspace)) {
      _changed();
      return;
    }
    _workspace?.removeListener(_changed);
    _events?.cancel();
    _workspace = workspace;
    _liveRecovery?.bind(workspace);
    if (!appForeground) workspace?.setForeground(false);
    _bindDesktop(workspace);
    if (ownsSystemIntegration) presence.bind(workspace?.client);
    if (ownsSystemIntegration) {
      dockUnread.bind(workspace);
      reconciler.bind(workspace);
      stayOnline.bindServer(workspace != null);
    }
    workspace?.addListener(_changed);
    _events = workspace?.client.events.listen(_event);
    _changed();
    final link = _pendingLink, tap = _pendingTap;
    final replaceInitial = _pendingTapInitial;
    _pendingLink = null;
    _pendingTap = null;
    _pendingTapInitial = false;
    if (workspace != null) {
      final before = _navigation;
      if (link != null) receiveLink(link);
      if (tap != null) _tap(tap, replaceInitial: replaceInitial);
      if (_navigation != before) openedByBinding = _opening;
      // After the app root has restored the last place, in this same turn:
      // that is where closing the bubble goes back to.
      // ignore: raft_lints/avoid_unreviewed_idle_work -- One microtask per workspace a bubble opens into; never reschedules.
      if (bubbles.open != null) scheduleMicrotask(_showBubble);
    }
  }

  ConversationBubbles get bubbles => notifications.bubbles;

  /// A bubble shows Raft now. One that starts it opens its own conversation:
  /// the server list on the way there is not for the person.
  bool get inBubble => bubbles.open != null;

  /// Where the person was in Raft before a bubble opened: the same workspace
  /// shows the bubble's conversation, and goes back there when it closes.
  ({WorkspaceController workspace, String authority, int index, Uri uri})?
  _beforeBubble;

  /// Where the person is in [w]; a bubble's conversation is not a place they
  /// went to, so the next start does not open there.
  Uri placeOf(WorkspaceController w) => switch (_beforeBubble) {
    final before? when identical(before.workspace, w) => before.uri,
    _ => w.location.uri,
  };

  void _bubbleOpened(String payload) {
    notifications.bubbleOpened(payload);
    _showBubble();
  }

  Future<BubbleArt?> _bubbleArt(String payload, BubbleSender sender) async {
    final w = _workspace, target = w == null ? null : _targetOf(payload, w);
    return w == null || target == null ? null : bubbleArt(w, target, sender);
  }

  /// Also when the workspace arrives: a bubble can start the app.
  void _showBubble() {
    final open = bubbles.open, w = _workspace;
    if (_closed || open == null || w?.client.user == null) return;
    final target = _targetOf(open.payload, w!);
    if (target == null) return;
    _beforeBubble ??= (
      workspace: w,
      authority: w.navigationAuthority,
      index: w.navigation.index,
      uri: w.location.uri,
    );
    final parent = target.parentMessageId;
    final object = ObjectWindowRoute(
      kind: parent == null ? ObjectWindowKind.chat : ObjectWindowKind.thread,
      key: parent == null ? target.channelId : '${target.channelId}:$parent',
      location: _destination(w, target, target.kind == 'dm').uri,
    );
    w.navigation.unbindObjectWindow();
    bubbles
      ..leaveFor = null
      ..window = BubbleWindow(object, bubbles);
    unawaited(
      navigate(target).then((_) {
        // It may have opened before the window was on the screen, which is
        // when opening a conversation would not read it.
        if (bubbles.open == open && identical(_workspace, w)) {
          unawaited(w.markRead(target.conversationId));
        }
      }),
    );
    w.notifyListeners();
  }

  void _bubbleClosed() {
    notifications.bubbleClosed();
    final leaveFor = bubbles.leaveFor;
    bubbles.leaveFor = null;
    _workspace?.navigation.unbindObjectWindow();
    _workspace?.notifyListeners();
    // Its messages must not pull the person back into the conversation.
    _navigation++;
    _bubbleView = _viewSize;
    if (leaveFor != null) {
      _beforeBubble = null;
      unawaited(onOpenLocation?.call(leaveFor));
    }
  }

  /// The size of the closed bubble's window.
  Size? _bubbleView;
  static Size? get _viewSize =>
      WidgetsBinding.instance.platformDispatcher.implicitView?.physicalSize;

  /// The app is in its own window again: back to where the person was. Not
  /// sooner: a list laid out in the bubble's size keeps another place.
  @override
  void didChangeMetrics() {
    if (_viewSize != _bubbleView) _leaveBubblePlace();
  }

  /// Back to where the person was before the bubble that has closed. A
  /// notification or link that opens Raft does this first: the window's size
  /// comes later, and would take the person back from there.
  void _leaveBubblePlace() {
    final before = _beforeBubble;
    if (before == null || bubbles.open != null) return;
    _beforeBubble = null;
    if (!identical(before.workspace, _workspace)) return;
    unawaited(
      visitWorkspaceHistory(
        before.workspace,
        before.index,
        authority: before.authority,
        expectedUri: before.uri,
      ),
    );
  }

  /// The person is looking at [target] or at the whole app: no alert. A
  /// bubble shows only its own conversation.
  bool _attending(WorkspaceController w, ContentTarget target) =>
      switch (bubbles.conversation) {
        final String open => w.foreground && open == target.conversationId,
        null => w.foreground || notifications.deliveryAllowed?.call() == false,
      };

  String? get currentScope {
    final c = _workspace?.client;
    if (c?.user == null || c?.serverId == null) return null;
    return '${c!.origin}\n${c.user!.id}\n${c.serverId}';
  }

  String? _seededLevels;
  bool _seedQueued = false;

  /// Channel payloads carry their explicit `notificationLevel` (Web
  /// NotificationRuntime seeds the store from the channel lists). Compared
  /// by content, not list identity, and applied after the current listener
  /// pass, so a store change never re-enters the workspace's notification.
  void _seedLevels() {
    final w = _workspace, server = w?.server?.id;
    if (w == null || server == null || w.client.user == null) return;
    final rows = [
      for (final c in w.channels)
        if (c.json.containsKey('notificationLevel')) c,
    ];
    final signature = [
      server,
      for (final c in rows) '${c.id}=${c.json['notificationLevel']}',
    ].join('|');
    if (signature == _seededLevels || _seedQueued) return;
    _seedQueued = true;
    // ignore: raft_lints/avoid_unreviewed_idle_work -- One-shot, only when the channel list's levels changed (signature), and never re-queued while pending.
    scheduleMicrotask(() {
      _seedQueued = false;
      if (_closed || !identical(_workspace, w) || w.server?.id != server) {
        return;
      }
      _seededLevels = signature;
      NotificationSettingsStore.of(w.client).seedChannels(server, rows);
    });
  }

  void _changed() {
    _openWaitingDataExportLink();
    _seedLevels();
    if (!ownsSystemIntegration) return;
    unawaited(tray.configure(notifications.localize));
    stayOnline.sync();
    final scope = currentScope;
    if (_scope == scope) return;
    _scope = scope;
    _epoch++;
    _navigation++;
    _delivered.clear();
    _inFlight.clear();
    unawaited(background.bind(null, false).catchError((Object _) {}));
    unawaited(
      scope == null
          ? notifications.detachWorkspace(dockUnread.counts.notificationAccount)
          : notifications.bindAuthenticatedWorkspace(scope),
    );
  }

  /// A data export link that waited for the account's servers opens once
  /// they are read.
  void _openWaitingDataExportLink() {
    final link = _pendingLink, w = _workspace;
    if (link == null ||
        w == null ||
        w.client.user == null ||
        w.servers.isEmpty ||
        !isDataExportLink(link)) {
      return;
    }
    _pendingLink = null;
    receiveLink(link);
  }

  void _notificationSettingsChanged() {
    unawaited(dockUnread.resync());
    reconciler.notificationsChanged();
    if (!_workspaceBindingResolved || _closed) return;
    unawaited(
      background
          .bind(currentScope, notifications.enabled)
          .then((_) {
            if (!_closed) notifications.setBackgroundError(null);
          })
          .catchError((Object _) {
            if (!_closed) {
              notifications.setBackgroundError(
                'Background Activity checks could not be scheduled. Open Raft to retry.',
              );
            }
          }),
    );
  }

  Future<bool> pollBackground() async {
    final w = _workspace, scope = _scope, epoch = _epoch;
    if (w == null ||
        scope == null ||
        !notifications.enabled ||
        w.foreground ||
        notifications.deliveryAllowed?.call() == false) {
      return true;
    }
    bool valid() =>
        !_closed &&
        _workspace == w &&
        _scope == scope &&
        _epoch == epoch &&
        !w.foreground;
    return BackgroundInboxPoller(
      client: w.client,
      store: background.store,
      // Levels decide in the poller (BackgroundNotificationPolicy).
      authorize: (target, _) async => authorize(w, target, valid),
      suppress: (_) => w.foreground,
      deliver: (alert, selected) async {
        if (!valid() || selected != scope || !notifications.enabled) {
          return false;
        }
        await notifications.show(
          title: alert.title,
          body: alert.body,
          payload: notificationPayload(w.client, alert.target),
        );
        return valid() && notifications.enabled && notifications.error == null;
      },
    ).run();
  }

  void receiveLink(Uri uri) {
    if (_closed ||
        uri.scheme == 'raft' && uri.host == 'oauth' ||
        isNativePasskeyStepUpCallback(uri)) {
      return;
    }
    if (NativeSharing.isIncomingShareLink(uri)) {
      onIncomingShare?.call();
      return;
    }
    if (notifications.receiveWindowsActivation(uri)) return;
    // raft://v1/join/<token>: an invite opens the invite page, signed in or not.
    final owner = _workspace;
    final appLink = RaftAppLinks.accepts(
      uri,
      on: appLinks,
      api: owner?.client.origin,
      frontend: owner == null
          ? null
          : ContentLinks.originFor(owner.client.origin).origin,
    );
    final native =
        uri.scheme == 'raft' &&
        uri.host == 'v1' &&
        !uri.hasPort &&
        uri.userInfo.isEmpty &&
        uri.toString().length <= 2048;
    if (!native && !appLink) return;
    if (const {
      'integration-invites',
      'external-invite',
      'server-connect-requests',
    }.contains(uri.pathSegments.firstOrNull)) {
      if (!RaftAppLinks.isPrivateInvite(uri) &&
          !RaftAppLinks.isExternalInvite(uri)) {
        return;
      }
      final handler = _onPrivateAppInvite;
      if (handler == null) {
        _pendingPrivateAppInvite = uri;
      } else {
        unawaited(
          Future<void>.sync(() => handler(uri)).catchError((Object _) {}),
        );
      }
      return;
    }
    if (native || appLink) {
      final invite = InviteLink.fromLocation(uri);
      if (invite != null && uri.toString().length <= 2048) {
        InviteRequests.instance.open(invite);
        return;
      }
    }
    final w = _workspace;
    if (w == null || w.client.user == null) {
      // Only a bounded content URI can wait for normal account restoration.
      if ((uri.scheme == 'raft' && uri.host == 'v1' || appLink) &&
          uri.toString().length <= 2048) {
        _pendingLink = uri;
      }
      return;
    }
    // The data export email's link: the settings page of that export, once
    // the account's servers are read (a cold start binds the workspace
    // before; [_changed] opens it when they land).
    if (appLink && isDataExportLink(uri)) {
      if (w.servers.isEmpty) {
        _pendingLink = uri;
        return;
      }
      final landing = dataExportAddress(uri, w), open = onOpenLocation;
      if (landing != null && open != null) {
        _leaveBubblePlace();
        unawaited(
          Future<void>.sync(() => open(landing)).catchError((Object _) {}),
        );
      }
      return;
    }
    final target = ContentTarget.parse(
      uri,
      origin: ContentLinks.originFor(w.client.origin),
    );
    if (target == null) return;
    _leaveBubblePlace();
    unawaited(navigate(target, externalLink: true));
  }

  /// Raises the window with the focus token the desktop sent for the click,
  /// which Wayland compositors and KWin need before they let it take focus.
  Future<void> _presentLinuxWindow() async {
    try {
      final token = await notifications.takeActivationToken();
      if (_linuxProbe) stderr.writeln('raft-probe present token=$token');
      await const MethodChannel(
        'app.raft/window',
      ).invokeMethod<void>('present', token == null ? null : {'token': token});
    } catch (_) {
      // A window that cannot be raised still opens the conversation.
    }
  }

  void _tap(String payload, {bool replaceInitial = false}) {
    if (_closed) return;
    if (_linuxProbe) stderr.writeln('raft-probe tap payload=$payload');
    unawaited(notifications.presentWindow().catchError((Object _) {}));
    if (notifications.platform == TargetPlatform.linux) {
      unawaited(_presentLinuxWindow());
    }
    if (payload == 'raft-notification-test' ||
        payload == NotificationReconciler.moreNotificationPayload) {
      return;
    }
    if (_workspace == null) {
      if (payload.length <= 4096) {
        _pendingTap = payload;
        // The first restored surface is startup state, not a visited Back entry.
        _pendingTapInitial = !_workspaceBindingResolved;
      }
      return;
    }
    final target = _targetOf(payload, _workspace!);
    if (target != null) {
      _leaveBubblePlace();
      unawaited(navigate(target, replaceEntry: replaceInitial));
    }
  }

  /// What a notification's [payload] opens in [w]; null for another account
  /// or server. Untrusted platform payloads cannot navigate.
  static ContentTarget? _targetOf(String payload, WorkspaceController w) {
    try {
      final data = jsonDecode(payload);
      final c = w.client;
      if (data is! Map ||
          data['origin'] != c.origin ||
          data['principal'] != c.user?.id ||
          data['serverId'] != c.serverId ||
          data['uri'] is! String) {
        return null;
      }
      final target = ContentTarget.parse(
        Uri.parse(data['uri']),
        origin: ContentLinks.originFor(c.origin),
      );
      return target?.serverId == c.serverId ? target : null;
    } catch (_) {
      return null;
    }
  }

  /// Conversations bubble; a task's comments keep the ordinary notification.
  static BubbleSender? _bubbleSender(Map push, ContentTarget target) {
    final id = push['senderId'], type = push['senderType'];
    final name = push['senderName'];
    return target.task == null &&
            id is String &&
            type is String &&
            name is String
        ? (id: id, type: type, name: name)
        : null;
  }

  /// The longest an alert waits for the Activity window to list its message.
  static const freshCap = Duration(milliseconds: 1500);

  Future<void> _event(RaftEvent event) async {
    if (event.name != 'notification:push' ||
        !notifications.receivesMessages ||
        !notifications.enabled ||
        event.payload is! Map) {
      return;
    }
    final w = _workspace, scope = _scope, epoch = _epoch;
    if (w == null || scope == null) return;
    final p = event.payload as Map;
    // The device plan (contract §1.3): while a computer is in use, or the
    // alert is held for "Phone alerts", the phone only updates its state.
    if (p['phoneAlert'] == false) return;
    final target = ContentTarget.fromNotification(p);
    if (target == null ||
        target.serverId != w.client.serverId ||
        p['title'] is! String ||
        p['body'] is! String) {
      return;
    }
    if (_attending(w, target)) return;
    final key = '${target.serverId}:${target.messageId}';
    if (_delivered.contains(key) || !_inFlight.add(key)) return;
    try {
      if (backgroundRefreshSupported &&
          await background.store.seen(scope, target.messageId!)) {
        return;
      }
      if (_closed || _workspace != w || _scope != scope || epoch != _epoch) {
        return;
      }
      // The server lists a new message in the inbox about a second after it
      // announces it. Read the Activity window now (in parallel with the
      // checks below) so that opening the app from this alert finds the
      // conversation current; the alert itself never waits past the cap.
      final fresh = w.services.activityUnreadIfBound?.reach(
        channelId: target.conversationId,
        messageId: target.messageId!,
        timeout: freshCap,
      );
      // Socket room delivery is an eligibility decision, not lasting authority.
      await authorize(
        w,
        target,
        () => !_closed && _workspace == w && _scope == scope && epoch == _epoch,
      );
      if (_closed || _workspace != w || _scope != scope || epoch != _epoch) {
        return;
      }
      if (fresh != null) {
        await fresh;
        if (_closed || _workspace != w || _scope != scope || epoch != _epoch) {
          return;
        }
      }
      // The server applied the levels, mutes, pause and quiet hours.
      if (_attending(w, target)) return;
      _delivered.add(key);
      if (_delivered.length > 1000) _delivered.remove(_delivered.first);
      // The conversation's Activity count after the window reached this
      // message: the number the in-app badge and the launcher badge show.
      // The fixed phrases in the display language (contract §1.5): `title`
      // is `title · subtitle`, so a translated title joins the subtitle.
      final subtitle = p['subtitle'] is String ? p['subtitle'] as String : null;
      final localized = localizeNotificationText(
        (
          title: subtitle == null
              ? p['title'] as String
              : (p['title'] as String).endsWith(' · $subtitle')
              ? (p['title'] as String).substring(
                  0,
                  (p['title'] as String).length - subtitle.length - 3,
                )
              : p['title'] as String,
          subtitle: subtitle,
          body: p['body'] as String,
        ),
        p['localization'],
        notifications.localize,
      );
      final text = (
        title: joinNotificationTitle(localized.title, localized.subtitle),
        body: localized.body,
      );
      final unread = activityRowUnread(
        w.services.activityUnreadIfBound?.acceptedRows ?? const [],
        target.conversationId,
      );
      await notifications.show(
        title: text.title.substring(0, text.title.length.clamp(0, 160)),
        body: text.body.substring(0, text.body.length.clamp(0, 512)),
        payload: notificationPayload(w.client, target),
        unread: unread,
        seq: notificationSeq(p['seq']),
        sender: _bubbleSender(p, target),
      );
      if (backgroundRefreshSupported &&
          !_closed &&
          _workspace == w &&
          _scope == scope &&
          epoch == _epoch &&
          notifications.enabled &&
          notifications.error == null) {
        await background.store.mark(scope, target.messageId!);
      }
    } catch (_) {
      /* Revocation, stale requests or offline context suppress alerts. */
    } finally {
      if (epoch == _epoch) _inFlight.remove(key);
    }
  }

  /// Opens [target] without waiting for the network. The destination is
  /// published from what the device already knows (the selected workspace's
  /// cached channel list, or just its URL, which the workspace view renders as
  /// a loading channel), and membership, channel and message authority are
  /// verified concurrently. A denial reverts the optimistic entry and reports
  /// the failure; nothing is sent or written on the strength of the cache.
  Future<void> navigate(
    ContentTarget target, {
    bool replaceEntry = false,
    bool externalLink = false,
  }) async {
    final w = _workspace,
        scope = currentScope,
        epoch = _epoch,
        navigation = ++_navigation;
    if (w == null || scope == null) return;
    _clearMessageLinkFailure(w);
    final messageLanding = externalLink && target.messageId != null;
    bool valid() =>
        !_closed &&
        _workspace == w &&
        currentScope == scope &&
        _epoch == epoch &&
        _navigation == navigation;
    final slug = w.location.serverSlug;
    final ownWorkspace = target.serverId != null
        ? target.serverId == w.client.serverId
        : target.serverSlug == slug;
    final known = !ownWorkspace
        ? null
        : [...w.channels, ...w.dms]
              .where(
                (c) =>
                    c.id == target.channelId &&
                    w.can('viewChannel', resource: c),
              )
              .firstOrNull;
    final previous = w.location;
    final previousIndex = w.navigation.index;
    var published = false, replacedEntry = replaceEntry;
    _opening = ContentOpening.waiting;
    // Verification starts first so it overlaps the page opening below.
    RaftChannel? backChannel;
    final authorization = _authorizeContent(
      w.client,
      target,
      valid,
      onConversation: messageLanding
          ? (channel) => backChannel = channel
          : null,
    );
    unawaited(authorization.then<void>((_) {}, onError: (Object _) {}));
    unawaited(
      w.readReceipts.hydrate(
        target.channelId,
        detail: authorization.then(
          (accepted) =>
              accepted.$2.id == target.channelId ? accepted.$2.json : null,
        ),
      ),
    );
    try {
      Future<void>? opening;
      if (target.task == null && known != null && known.type != 'task') {
        published = true;
        opening = _open(w, target, known, replaceEntry: replaceEntry);
        // Its failure is reported once, below, after verification settles.
        unawaited(opening.then<void>((_) {}, onError: (Object _) {}));
      } else if (target.task == null && known == null && ownWorkspace) {
        // Unknown to the device: show the destination's loading shell now.
        published = true;
        w.navigation.navigate(
          _destination(w, target, target.kind == 'dm'),
          kind: replaceEntry
              ? RaftNavigationKind.replace
              : RaftNavigationKind.push,
        );
        replacedEntry = true;
        w.notifyListeners();
      }
      if (published) _opening = ContentOpening.shown;
      final (server, channel, resolved) = await authorization;
      if (!valid()) return;
      // Content links never switch the signed-in account or coordinator origin.
      // Cross-server links require an explicit server selection in the app first.
      if (server.id != w.client.serverId) {
        throw const RaftApiException('Unavailable server.');
      }
      if (resolved.task != null) {
        if (!w.can('viewChannel', resource: channel)) {
          throw const RaftApiException('Unavailable channel.');
        }
        w.navigation.navigateTask(
          _destination(w, resolved, channel.type == 'dm'),
          kind: replacedEntry
              ? RaftNavigationKind.replace
              : RaftNavigationKind.push,
        );
        w.notifyListeners();
        return;
      }
      if (target.parentMessageId != null &&
          !w.can('viewChannel', resource: channel)) {
        throw const RaftApiException('Unavailable channel.');
      }
      opening ??= _open(w, resolved, channel, replaceEntry: replacedEntry);
      await opening;
    } catch (error) {
      if (!valid()) return;
      if (published) _revert(w, previous, previousIndex, replaceEntry);
      if (messageLanding &&
          (error is _UnavailableContentLink ||
              error is RaftApiException &&
                  const {403, 404, 410}.contains(error.status))) {
        w.navigation.messageLinkFailure = MessageLinkLanding(
          authority: w.navigationAuthority,
          revision: w.navigationRevision,
          onBack: () {
            _clearMessageLinkFailure(w);
            final channel = backChannel;
            if (valid() &&
                channel != null &&
                w.can('viewChannel', resource: channel)) {
              final destination = _destination(
                w,
                ContentTarget(channelId: channel.id),
                channel.type == 'dm',
              );
              w.closeThread(navigate: false);
              w.navigation.navigate(
                destination,
                kind: RaftNavigationKind.replace,
              );
              unawaited(w.selectChannel(channel, navigate: false));
            }
          },
        );
        w.notifyListeners();
        return;
      }
      // ignore: raft_lints/avoid_imperative_notice_state -- Workspace-level w.error is shown once as a toast by workspace_view.syncWorkspaceError and cleared there (self-dismissing).
      w.setError('This link is unavailable for the current account or server.');
    }
  }

  void _clearMessageLinkFailure(WorkspaceController w) {
    if (w.navigation.messageLinkFailure == null) return;
    w.navigation.messageLinkFailure = null;
    w.notifyListeners();
  }

  RaftLocation _destination(
    WorkspaceController w,
    ContentTarget target,
    bool dm,
  ) {
    final base = RaftLocation.at(
      serverSlug: w.location.serverSlug,
      route: dm ? RaftRoute.dm : RaftRoute.channel,
      entityId: target.channelId,
    );
    if (target.task case final task?) {
      return base.withTaskConversation(
        target.channelId,
        task.id,
        focusedMessageId: target.messageId,
        conversationId: task.conversationId,
      );
    }
    return target.parentMessageId != null
        ? base.withQuery({
            'thread': '${target.channelId}:${target.parentMessageId}',
            'msg': target.messageId,
          })
        : target.messageId != null
        ? base.withQuery({'msg': target.messageId})
        : base;
  }

  /// Publishes [channel]'s destination and loads it. Everything before the
  /// first await runs synchronously, so the page opens on the next frame.
  Future<void> _open(
    WorkspaceController w,
    ContentTarget target,
    RaftChannel channel, {
    required bool replaceEntry,
  }) async {
    if (target.parentMessageId != null) {
      if (!w.can('viewChannel', resource: channel)) {
        throw const RaftApiException('Unavailable channel.');
      }
      // Publish the complete destination once. The parent channel tail and
      // reply window then load independently, without an intermediate page.
      w.navigation.navigate(
        _destination(w, target, channel.type == 'dm'),
        kind: replaceEntry
            ? RaftNavigationKind.replace
            : RaftNavigationKind.push,
      );
      w.channel = channel;
      final opening = w.openThreadIdentity(
        parentChannelId: channel.id,
        parentMessageId: target.parentMessageId!,
        focusedMessageId: target.messageId,
        initialThreadChannelId: target.threadId,
        navigate: false,
      );
      await Future.wait([
        opening,
        w.selectChannel(channel, navigate: false, preserveThread: true),
      ]);
    } else {
      await w.jumpToMessage(
        target.channelId,
        target.messageId,
        replaceEntry: replaceEntry,
      );
    }
  }

  /// A denied optimistic entry leaves as Back would: the history entry it
  /// added is dropped (or, for a replaced start page, restored) and the
  /// workspace follows the location again.
  void _revert(
    WorkspaceController w,
    RaftLocation previous,
    int previousIndex,
    bool replaced,
  ) {
    if (replaced) {
      w.navigation.navigate(previous, kind: RaftNavigationKind.replace);
    } else if (w.navigation.index > previousIndex && previousIndex >= 0) {
      w.navigation.back();
    } else {
      return;
    }
    final next = w.location;
    if (next.thread == null) w.closeThread(navigate: false);
    w.notifyListeners();
    if ({RaftRoute.channel, RaftRoute.dm}.contains(next.route) &&
        w.channel?.id != next.entityId) {
      unawaited(
        w.jumpToMessage(next.entityId!, next.messageId, navigate: false),
      );
    }
  }

  static Future<RaftRecord> authorize(
    WorkspaceController w,
    ContentTarget target,
    bool Function() valid,
  ) => authorizeClient(w.client, target, valid);

  static Future<RaftRecord> authorizeClient(
    RaftClient client,
    ContentTarget target,
    bool Function() valid,
  ) async => (await _authorizeContent(client, target, valid)).$1;

  static Future<(RaftRecord, RaftChannel, ContentTarget)> _authorizeContent(
    RaftClient client,
    ContentTarget requested,
    bool Function() valid, {
    void Function(RaftChannel)? onConversation,
  }) async {
    final rows = await client.servers();
    if (!valid()) throw const RaftApiException('Stale content link.');
    final server = rows
        .where(
          (s) => requested.serverId != null
              ? s.id == requested.serverId
              : s.string('slug') == requested.serverSlug,
        )
        .firstOrNull;
    if (server == null || server.id != client.serverId) {
      throw const _UnavailableContentLink('Unavailable server.');
    }
    Future<Map> scopedChannel(String id) async {
      final channel = await client.get('/channels/$id');
      if (!valid() ||
          channel is! Map ||
          channel['id'] != id ||
          channel['serverId'] != server.id) {
        throw const _UnavailableContentLink('Unavailable channel.');
      }
      return channel;
    }

    var target = requested;
    var channel = await scopedChannel(target.channelId);
    Map? taskDetail;
    if (target.serverSlug != null &&
        target.parentMessageId == null &&
        target.messageId != null &&
        channel['type'] == 'task') {
      final parent = channel['parentChannelId'], taskId = channel['taskId'];
      if (parent is! String ||
          taskId is! String ||
          !ContentTarget.validId(parent) ||
          !ContentTarget.validId(taskId)) {
        throw const _UnavailableContentLink('Unavailable task conversation.');
      }
      taskDetail = channel;
      target = ContentTarget(
        serverId: server.id,
        channelId: parent,
        messageId: requested.messageId,
        task: (id: taskId, conversationId: requested.channelId),
      );
      channel = await scopedChannel(parent);
    }
    final conversation = RaftChannel(Map<String, dynamic>.from(channel));
    onConversation?.call(conversation);
    if (target.messageId != null) {
      final task = target.task;
      if (task != null) {
        await authorizeTaskConversation(
          client,
          conversationId: task.conversationId,
          serverId: server.id,
          taskId: task.id,
          parentChannelId: target.channelId,
          current: valid,
          channelDetail: taskDetail,
        );
      }
      final context = await client.get(
        '/messages/context/${target.messageId}',
        query: {'channelId': task?.conversationId ?? target.channelId},
      );
      if (!valid() || context is! Map || context['messages'] is! List) {
        throw const _UnavailableContentLink('Unavailable message.');
      }
      final canonicalMessage = context['canonicalTarget'];
      final rows = context['messages'] as List;
      final messageId = _canonicalMessageId(
        target.messageId!,
        context['targetMessageId'],
      );
      final matched = rows.whereType<Map>().any(
        (row) =>
            row['id'] == messageId &&
            (task == null || row['channelId'] == task.conversationId),
      );
      if (messageId == null ||
          !matched &&
              (task != null ||
                  canonicalMessage is! Map ||
                  canonicalMessage['kind'] != 'thread' ||
                  canonicalMessage['messageId'] != messageId)) {
        throw const _UnavailableContentLink('Unavailable message.');
      }
      if (messageId != target.messageId) {
        target = ContentTarget(
          serverId: target.serverId,
          serverSlug: target.serverSlug,
          channelId: target.channelId,
          messageId: messageId,
          parentMessageId: target.parentMessageId,
          threadId: target.threadId,
          task: target.task,
          kind: target.kind,
        );
      }
      final canonical = context['canonicalTarget'];
      if (target.parentMessageId != null &&
          (canonical is! Map ||
              canonical['kind'] != 'thread' ||
              canonical['threadParentMessageId'] != target.parentMessageId ||
              target.threadId != null &&
                  canonical['threadChannelId'] != target.threadId)) {
        throw const _UnavailableContentLink('Unavailable thread.');
      }
    }
    return (server, conversation, target);
  }

  static final _shortMessageId = RegExp(r'^[0-9a-fA-F]{8}$');
  static final _fullMessageId = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  /// The message a link names, by its full id: a link may name it by an
  /// 8-hex short id, which `GET /messages/context/:id` answers with the
  /// full one it starts (Web 1.45 threadLinkIds.ts resolveMessageLinkIds,
  /// useOpenRaftPermalink.ts). Null when a short id was not answered so.
  static String? _canonicalMessageId(String requested, Object? answered) {
    if (!_shortMessageId.hasMatch(requested)) return requested;
    return answered is String &&
            _fullMessageId.hasMatch(answered) &&
            answered.toLowerCase().startsWith(requested.toLowerCase())
        ? answered
        : null;
  }

  void _bindDesktop(WorkspaceController? workspace) => desktop?.bind(
    workspace?.client,
    isMemberOf: (id) =>
        workspace != null && workspace.servers.any((s) => s.id == id),
  );

  /// Desktop presence counts what a person does in the window: a press, a
  /// key, a wheel turn (Web WEB_PRESENCE_INPUT_EVENTS; not pointer moves or
  /// scrolls the timeline makes by itself).
  void _hookInput() {
    if (_inputHooked) return;
    _inputHooked = true;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_pointer);
    HardwareKeyboard.instance.addHandler(_key);
  }

  void _pointer(PointerEvent event) {
    if (event is PointerDownEvent || event is PointerScrollEvent) {
      _input();
    } else if (!ownsSystemIntegration &&
        appForeground &&
        event is PointerPanZoomUpdateEvent &&
        event.panDelta != Offset.zero) {
      final workspace = _workspace;
      final id = workspace?.channel?.id;
      if (workspace == null || id == null) return;
      workspace.conversationReads.recordCompanionReadActivity(id);
      workspace.catchUpCompanionReadOnInput();
    }
  }

  bool _key(KeyEvent event) {
    if (event is KeyDownEvent) _input();
    return false;
  }

  void _input() {
    if (ownsSystemIntegration) {
      presence.input();
    } else if (appForeground) {
      _workspace?.catchUpCompanionReadOnInput();
    }
  }

  Future<void> _resolveInitialForeground() async {
    if (!_isDesktop || _appForeground != null) return;
    final active = await isAppWindowActive(platform: notifications.platform);
    // A lifecycle event received during the native read is newer evidence.
    if (!_closed && _appForeground == null) _setAppForeground(active);
  }

  void _setAppForeground(bool active) {
    final resumed = active && _appForeground != true;
    _appForeground = active;
    if (ownsSystemIntegration) presence.setAttended(active);
    if (resumed && ownsSystemIntegration) {
      unawaited(dockUnread.resync());
      unawaited(dockUnread.refresh());
    }
    if (!active) _workspace?.setForeground(false);
    onForegroundChanged?.call();
  }

  void resumeLiveSession(WorkspaceController workspace) {
    workspace.resumeLiveSession(
      rereadActivity:
          _liveRecovery?.takeResumeRead(mobile: !_isDesktop) ?? true,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _liveRecovery?.noteHidden();
    }
    _setAppForeground(state == AppLifecycleState.resumed);
    if (_linuxProbe) {
      stderr.writeln('raft-probe lifecycle=$state');
      unawaited(_linuxProbeSend());
    }
  }

  Future<void> dispose() async {
    if (_closed) return;
    _closed = true;
    _onPrivateAppInvite = null;
    _pendingPrivateAppInvite = null;
    _pendingLink = null;
    _liveRecovery?.dispose();
    onForegroundChanged = null;
    WidgetsBinding.instance.removeObserver(this);
    desktop?.dispose();
    presence.dispose();
    if (_inputHooked) {
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_pointer);
      HardwareKeyboard.instance.removeHandler(_key);
    }
    reconciler.dispose();
    if (ownsSystemIntegration) {
      stayOnline.bindAccount(null);
      await dockUnread.dispose();
      await tray.dispose();
    }
    _epoch++;
    _navigation++;
    _workspace?.removeListener(_changed);
    await _events?.cancel();
    await _linkSubscription?.cancel();
    notifications.removeListener(_notificationSettingsChanged);
    if (ownsSystemIntegration) {
      await background.bind(null, false);
      notifications.onTap = null;
      await notifications.bind(null);
    }
  }
}

class _UnavailableContentLink extends RaftApiException {
  const _UnavailableContentLink(super.message);
}
