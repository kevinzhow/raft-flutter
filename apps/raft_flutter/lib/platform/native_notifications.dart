import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'android_permissions.dart';
import 'background_inbox.dart';
import 'background_notifications.dart'
    show
        notificationInitialization,
        messageChannelDescription,
        messageChannelId,
        messageChannelName,
        quietChannelDescription,
        quietChannelId,
        quietChannelName;
import 'content_target.dart';
import 'linux_activation_token.dart';
import 'linux_desktop_identity.dart';
import 'windows_notifications.dart';

class NotificationPreferenceStore {
  Future<bool?> read(String key) async {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    return p.getBool(key);
  }

  Future<bool> write(String key, bool value) async =>
      (await SharedPreferences.getInstance()).setBool(key, value);
}

class NativeNotificationService extends ChangeNotifier {
  NativeNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    NotificationPreferenceStore? preferences,
    TargetPlatform? platform,
    WindowsNotifications? windows,
    this.linuxDetails,
    LinuxActivationTokens? activationTokens,
    this.androidPermissions = const AndroidPermissions(),
    this.ownsSystemIntegration = true,
  }) : // Only the production plugin listens on the member's real session bus.
       _activationTokens =
           activationTokens ??
           (plugin == null ? LinuxActivationTokens() : null),
       _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _platform = platform ?? defaultTargetPlatform,
       _preferences = preferences ?? NotificationPreferenceStore(),
       _windows = windows ?? WindowsNotifications();
  final WindowsNotifications _windows;
  final bool ownsSystemIntegration;

  final AndroidPermissions androidPermissions;

  final LinuxActivationTokens? _activationTokens;

  Future<String?> takeActivationToken() async =>
      await _activationTokens?.take();

  final LinuxNotificationDetails Function()? linuxDetails;

  bool _bodyMarkup = false;
  final TargetPlatform _platform;
  final FlutterLocalNotificationsPlugin _plugin;
  final NotificationPreferenceStore _preferences;
  Future<void> _preferenceTail = Future.value();
  int _preferenceRevision = 0;
  Future<void>? _initializing;
  Future<bool>? _permissionRequest;
  bool activationAsked = false, activationDismissed = false;
  bool _activationHistoryReady = false;
  Future<void> _tail = Future.value();
  String? _scope, _detachedAccount;
  int _epoch = 0, _id = 0;

  final Map<String, LiveNotice> _live = {};

  Future<void> get idle async {
    Future<void> tail;
    do {
      tail = _tail;
      await tail;
    } while (!identical(tail, _tail));
  }

  Map<String, int> get liveUnread => {
    for (final e in _live.entries) e.key: e.value.unread,
  };

  String Function(String source) localize = (source) => source;
  bool enabled = false, permitted = false, available = false;

  bool initialized = false;
  bool _wanted = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- error clears when the principal changes (bind), on the next successful permission check/enable/delivery; backgroundError is set by its owner via setBackgroundError(null).
  String? error, backgroundError;

  static const _unavailable =
      'System notifications are unavailable on this device.';
  void setBackgroundError(String? value) {
    if (backgroundError == value) return;
    backgroundError = value;
    notifyListeners();
  }

  void Function(String)? onTap;

  bool Function()? deliveryAllowed;
  TargetPlatform get platform => _platform;

  bool permissionPromptSkipped = false;
  bool get receivesMessages =>
      _platform == TargetPlatform.android ||
      _platform == TargetPlatform.iOS ||
      _platform == TargetPlatform.macOS ||
      _platform == TargetPlatform.linux;
  bool get canOpenSettings =>
      _platform == TargetPlatform.android ||
      _platform == TargetPlatform.iOS ||
      _platform == TargetPlatform.macOS ||
      _platform == TargetPlatform.windows;

  bool get systemManaged =>
      _platform == TargetPlatform.macOS ||
      _platform == TargetPlatform.windows ||
      _platform == TargetPlatform.linux;

  bool get hasPermissionPrompt => const {
    TargetPlatform.macOS,
    TargetPlatform.iOS,
    TargetPlatform.android,
  }.contains(_platform);

  void _updateEnabled() {
    enabled =
        _scope != null && available && permitted && (systemManaged || _wanted);
  }

  Future<bool> _permission({bool request = false}) async {
    if (!ownsSystemIntegration) return false;
    if (_platform == TargetPlatform.windows) return _windows.permitted();
    if (_platform == TargetPlatform.iOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (request) {
        return await ios?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      return (await ios?.checkPermissions())?.isEnabled ?? false;
    }
    if (_platform == TargetPlatform.macOS) {
      final mac = _plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >();
      if (request) {
        return await mac?.requestPermissions(alert: true, sound: true) ?? false;
      }
      return (await mac?.checkPermissions())?.isEnabled ?? false;
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final allowed =
        (request
            ? await android?.requestNotificationsPermission()
            : await android?.areNotificationsEnabled()) ??
        false;
    return allowed && !await _messageChannelBlocked(android);
  }

  Future<bool> _messageChannelBlocked(
    AndroidFlutterLocalNotificationsPlugin? android,
  ) async {
    try {
      final channels = await android?.getNotificationChannels();
      return channels?.any(
            (c) => c.id == messageChannelId && c.importance == Importance.none,
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _promptBlocked() async {
    if (_platform != TargetPlatform.android) return false;
    if (await _permission()) return false;
    final status = await androidPermissions.status(
      AndroidPermissions.postNotifications,
    );
    if (status == null) return false;
    if (status.sdk < 33 || status.granted) return true;
    return !status.canPrompt(
      asked: await _preferences.read(_permissionKey) == true,
    );
  }

  Future<void> initialize() => _initializing ??= _initialize();
  Future<void> _initialize() async {
    if (!ownsSystemIntegration) {
      initialized = true;
      return;
    }
    try {
      if (_platform == TargetPlatform.windows) {
        _windows.onTap = (payload) => onTap?.call(payload);
        await _windows.initialize();
        available = true;
        permitted = await _permission();
      } else {
        final result = await _plugin.initialize(
          settings: notificationInitialization,
          onDidReceiveNotificationResponse: (response) {
            if (response.payload != null) onTap?.call(response.payload!);
          },
        );
        available =
            _platform == TargetPlatform.macOS || _platform == TargetPlatform.iOS
            ? result != null
            : result == true;
        if (canOpenSettings) {
          permitted = await _permission();
          final launch = await _plugin.getNotificationAppLaunchDetails();
          final payload = launch?.notificationResponse?.payload;
          if (launch?.didNotificationLaunchApp == true && payload != null) {
            onTap?.call(payload);
          }
        } else {
          permitted = available;
          if (available && _platform == TargetPlatform.linux) {
            _activationTokens?.start();
            await _readLinuxCapabilities();
          }
        }
      }
    } catch (_) {
      error = _unavailable;
    }
    initialized = true;
    if (available) {
      try {
        await _cancelAll();
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> _readLinuxCapabilities() async {
    try {
      final linux = _plugin
          .resolvePlatformSpecificImplementation<
            LinuxFlutterLocalNotificationsPlugin
          >();
      _bodyMarkup = (await linux?.getCapabilities())?.bodyMarkup ?? false;
    } catch (_) {
      _bodyMarkup = false;
    }
  }

  Future<void> bind(String? scope) async {
    if (!ownsSystemIntegration) return;
    _detachedAccount = null;
    if (_scope == scope) return;
    _scope = scope;
    _activationHistoryReady = false;
    final epoch = ++_epoch;
    final revision = ++_preferenceRevision;
    enabled = false;
    _wanted = false;
    if (error != _unavailable) error = null;
    _tail = _tail.then((_) async {
      await initialize();
      if (available) {
        try {
          await _cancelAll();
        } catch (_) {}
      }
    });
    await _tail;
    if (scope != null && !systemManaged) {
      try {
        await _preferenceTail;
        final wanted =
            await _preferences.read(_key(scope)) ?? hasPermissionPrompt;
        if (epoch != _epoch || revision != _preferenceRevision) return;
        _wanted = wanted;
      } catch (_) {
        if (epoch != _epoch || revision != _preferenceRevision) return;
        _wanted = false;
        error = 'Notification settings could not be loaded on this device.';
      }
    }
    _updateEnabled();
    notifyListeners();
  }

  bool _belongsToAccount(String account) {
    final fields = _scope?.split('\n');
    return fields?.length == 3 && fields!.take(2).join('\n') == account;
  }

  Future<void> detachWorkspace(String? account) async {
    if (_platform != TargetPlatform.android ||
        account == null ||
        !_belongsToAccount(account)) {
      await bindAuthenticatedWorkspace(null);
      return;
    }
    _detachedAccount = account;
  }

  Future<void> maintainAccountUnread({
    required String account,
    required int total,
    required Set<String> members,
    required String residualKey,
    required String residualPayload,
  }) async {
    final epoch = _epoch, scope = _scope;
    bool current() =>
        epoch == _epoch &&
        scope == _scope &&
        _detachedAccount == account &&
        _belongsToAccount(account);
    _tail = _tail
        .then((_) async {
          if (!current()) return;
          final server = _scope!.split('\n').last;
          if (total == 0 || !members.contains(server)) {
            await _cancelAll();
            if (!current()) return;
            return;
          }
          final residual = _live[residualKey];
          if (residual == null) return;
          final accounted = _live.entries
              .where((entry) => entry.key != residualKey)
              .fold<int>(0, (sum, entry) => sum + entry.value.unread);
          final wanted = total > accounted ? total - accounted : 0;
          if (wanted == residual.unread) return;
          if (wanted == 0) {
            await _cancel(residual.id);
            if (!current()) return;
            _live.remove(residualKey);
          } else {
            await refreshPermission();
            if (!current() || !enabled || !permitted || !available) return;
            final body = localize('{count} unread')
                .replaceAll('{count}', '$wanted');
            await _show(
              id: residual.id,
              title: residual.title,
              body: body,
              payload: residualPayload,
              unread: wanted,
              quiet: true,
              update: true,
            );
            if (!current()) return;
            _live[residualKey] = LiveNotice(
              id: residual.id,
              unread: wanted,
              quiet: true,
              title: residual.title,
              body: body,
            );
          }
          if (!current()) return;
          await _syncSummary();
        })
        .catchError((Object _) {});
    await _tail;
  }

  Future<void> bindAuthenticatedWorkspace(String? scope) async {
    if (!ownsSystemIntegration) return;
    await bind(scope);
    if (_scope != scope || scope == null || !hasPermissionPrompt) return;
    final epoch = _epoch;
    try {
      final asked = await _preferences.read(_permissionKey) == true;
      if (epoch != _epoch) return;
      activationAsked = asked;
      _activationHistoryReady = true;
    } catch (_) {
      if (epoch != _epoch) return;
      activationAsked = true;
      _activationHistoryReady = true;
      error = 'Notification settings could not be loaded on this device.';
    }
    await refreshPermission();
  }

  String get _permissionKey =>
      'raft.notifications.initial-permission.${_platform.name}.v1';

  bool get showActivation =>
      initialized &&
      available &&
      _activationHistoryReady &&
      _scope != null &&
      hasPermissionPrompt &&
      !permitted &&
      !activationAsked &&
      !activationDismissed;

  void dismissActivation() {
    activationDismissed = true;
    notifyListeners();
  }

  Future<bool> _askPermission(String scope, int epoch) async {
    if (!await _preferences.write(_permissionKey, true)) {
      throw StateError('Permission request marker could not be saved.');
    }
    if (_scope != scope || epoch != _epoch) {
      await _preferences.write(_permissionKey, false);
      activationAsked = false;
      notifyListeners();
      return false;
    }
    try {
      final granted = await _permission(request: true);
      activationAsked = true;
      notifyListeners();
      return granted;
    } catch (_) {
      await _preferences.write(_permissionKey, false);
      rethrow;
    }
  }

  String _key(String scope) => notificationPreferenceKey(scope);

  Future<void> requestEnable(bool value) async {
    final scope = _scope, epoch = _epoch, revision = ++_preferenceRevision;
    if (scope == null) return;
    bool current() =>
        scope == _scope && epoch == _epoch && revision == _preferenceRevision;
    if (!value) {
      _wanted = false;
      enabled = false;
      notifyListeners();
    }
    await initialize();
    if (value && available && canOpenSettings) {
      try {
        final asked = Stopwatch()..start();
        final blocked = await _promptBlocked();
        final request = blocked
            ? Future.value(false)
            : hasPermissionPrompt
            ? (_permissionRequest ??= _askPermission(scope, epoch))
            : _permission(request: true);
        final bool permission;
        try {
          permission = await request;
        } finally {
          if (identical(_permissionRequest, request)) _permissionRequest = null;
        }
        if (!current()) return;
        permitted = permission;
        permissionPromptSkipped =
            !permission &&
            (_platform == TargetPlatform.android
                ? blocked
                : asked.elapsed < const Duration(milliseconds: 400));
      } catch (_) {
        if (!current()) return;
        permitted = false;
        enabled = false;
        _permissionRequest = null;
        _wanted = false;
        error = 'Notification settings could not be saved on this device.';
        notifyListeners();
        return;
      }
    }
    if (!current()) return;
    if (systemManaged) {
      _updateEnabled();
      error = value && !permitted
          ? 'Allow notifications in system settings to receive alerts.'
          : null;
      notifyListeners();
      return;
    }
    enabled = value && available && permitted;
    _wanted = hasPermissionPrompt ? value : enabled;
    error = value && !enabled
        ? 'Allow notifications in system settings to receive alerts.'
        : null;
    final savedValue = _wanted;
    _preferenceTail = _preferenceTail.then((_) async {
      if (!current()) return;
      try {
        if (!await _preferences.write(_key(scope), savedValue)) {
          throw StateError('Preference write failed.');
        }
      } catch (_) {
        if (current()) {
          enabled = false;
          _wanted = false;
          error = 'Notification settings could not be saved on this device.';
        }
      }
    });
    await _preferenceTail;
    if (!current()) return;
    if (!enabled) {
      _tail = _tail.then((_) async {
        if (available) {
          try {
            await _cancelAll();
          } catch (_) {}
        }
      });
      try {
        await _tail;
      } catch (_) {}
    }
    if (current()) notifyListeners();
  }

  Future<void> refreshPermission() async {
    await initialize();
    if (!canOpenSettings || !available) return;
    final epoch = _epoch, revision = _preferenceRevision;
    try {
      final permission = await _permission();
      if (epoch != _epoch || revision != _preferenceRevision) return;
      permitted = permission;
      _updateEnabled();
      if ((_wanted || systemManaged) && !permitted) {
        error = 'Allow notifications in system settings to receive alerts.';
      } else if (permitted) {
        error = null;
      }
      notifyListeners();
    } catch (_) {
      if (epoch != _epoch || revision != _preferenceRevision) return;
      enabled = false;
      permitted = false;
      error = 'System notification permission could not be checked.';
      notifyListeners();
    }
  }

  Future<void> show({
    required String title,
    required String body,
    required String payload,
    int? unread,
    bool quiet = false,
    String? conversation,
  }) async {
    final epoch = _epoch;
    _tail = _tail.then((_) async {
      await refreshPermission();
      if (epoch != _epoch ||
          !enabled ||
          _detachedAccount != null ||
          !permitted ||
          !available ||
          (!quiet && deliveryAllowed?.call() == false)) {
        return;
      }
      try {
        error = null;
        final key = conversation ?? _conversationOf(payload);
        final id = _notificationId(payload, key);
        final previous = key == null ? null : _live[key];
        final count = (unread ?? 0) > 0 ? unread! : (previous?.unread ?? 0) + 1;
        final asQuiet = quiet && (previous == null || previous.quiet);
        await _show(
          id: id,
          title: title,
          body: body,
          payload: payload,
          unread: count,
          quiet: asQuiet,
          update: previous != null && quiet,
        );
        if (key != null) {
          _live[key] = LiveNotice(
            id: id,
            unread: count,
            quiet: asQuiet,
            title: title,
            body: body,
          );
          await _syncSummary();
        }
      } catch (_) {
        error = 'The system notification could not be delivered.';
        notifyListeners();
      }
    });
    await _tail;
  }

  Future<void> cancelConversations(Iterable<String> conversations) async {
    final epoch = _epoch;
    final wanted = conversations.where(_live.containsKey).toList();
    if (wanted.isEmpty) return;
    _tail = _tail.then((_) async {
      if (epoch != _epoch || !available) return;
      for (final conversation in wanted) {
        final live = _live.remove(conversation);
        if (live == null) continue;
        try {
          await _cancel(live.id);
        } catch (_) {}
      }
      try {
        await _syncSummary();
      } catch (_) {}
    });
    await _tail;
  }

  String? _conversationOf(String payload) {
    try {
      final p = jsonDecode(payload);
      final target = ContentTarget.parse(
        Uri.parse(p['uri'] as String),
        origin: Uri(),
      );
      return target?.conversationId;
    } catch (_) {
      return null;
    }
  }

  int _notificationId(String payload, String? conversation) {
    if (conversation != null) {
      return conversationNotificationId(_scope!, conversation);
    }
    try {
      final p = jsonDecode(payload);
      final uri = Uri.parse(p['uri'] as String);
      final message = uri.queryParameters['messageId'] ?? uri.pathSegments.last;
      return messageNotificationId(_scope!, message);
    } catch (_) {
      return ++_id;
    }
  }

  Future<void> _syncSummary() async {
    if (_platform != TargetPlatform.android || _scope == null) return;
    final id = conversationNotificationId(_scope!, 'summary');
    if (_live.isEmpty) {
      await _cancel(id);
      return;
    }
    final total = _live.values.fold<int>(0, (sum, live) => sum + live.unread);
    final label = localize('{count} unread').replaceAll('{count}', '$total');
    await _plugin.show(
      id: id,
      title: 'Raft',
      body: label,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          quietChannelId,
          quietChannelName,
          channelDescription: quietChannelDescription,
          icon: 'ic_notification',
          importance: Importance.low,
          priority: Priority.low,
          groupKey: _groupKey,
          setAsGroupSummary: true,
          groupAlertBehavior: GroupAlertBehavior.children,
          onlyAlertOnce: true,
          visibility: NotificationVisibility.private,
          styleInformation: InboxStyleInformation(
            [
              for (final live in _live.values.take(7))
                '${live.title}: ${live.body}',
            ],
            contentTitle: 'Raft',
            summaryText: label,
          ),
        ),
      ),
    );
  }

  String get _groupKey => 'raft.messages.${_scope!.split('\n').last}';

  Future<bool> test({
    String title = 'Test notification',
    String body = 'System notifications are enabled. Click to return to Raft.',
  }) async {
    await initialize();
    if (!available) return false;
    try {
      if (canOpenSettings) {
        permitted = await _permission() || await _permission(request: true);
        if (systemManaged) {
          _updateEnabled();
          notifyListeners();
        }
        if (!permitted) {
          enabled = false;
          notifyListeners();
          return false;
        }
      }
      await _show(
        id: ++_id,
        title: title,
        body: body,
        payload: 'raft-notification-test',
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> openSettings() async {
    if (_platform == TargetPlatform.windows) {
      if (!await launchUrl(Uri.parse('ms-settings:notifications'))) {
        throw StateError('Windows notification settings could not be opened.');
      }
      return;
    }
    if (_platform == TargetPlatform.iOS) {
      await launchUrl(Uri.parse('app-settings:'));
      return;
    }
    if (_platform == TargetPlatform.android) {
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.openAppNotificationSettings();
    } else if (_platform == TargetPlatform.macOS) {
      await _plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >()
          ?.openAppNotificationSettings();
    }
  }

  Future<void> presentWindow() async {
    if (_platform == TargetPlatform.windows) await _windows.present();
  }

  Future<void> _cancelAll() {
    _live.clear();
    return _platform == TargetPlatform.windows
        ? _windows.cancelAll()
        : _plugin.cancelAll();
  }

  Future<void> _cancel(int id) => _platform == TargetPlatform.windows
      ? Future.value()
      : _plugin.cancel(id: id);

  Future<void> _show({
    required int id,
    required String title,
    required String body,
    required String payload,
    int? unread,
    bool quiet = false,
    bool update = false,
  }) => _platform == TargetPlatform.windows
      ? _windows.show(id: id, title: title, body: body, payload: payload)
      : _plugin.show(
          id: id,
          title: title,
          body: _platform == TargetPlatform.linux && _bodyMarkup
              ? linuxEscapeMarkup(body)
              : body,
          payload: payload,
          notificationDetails: _platform == TargetPlatform.linux
              ? NotificationDetails(
                  linux: (linuxDetails ?? _defaultLinuxDetails)(),
                )
              : _platform == TargetPlatform.android
              ? _androidDetails(
                  unread: unread,
                  quiet: quiet,
                  update: update,
                  group: _scope == null ? null : _groupKey,
                )
              : _darwinDetails(payload),
        );

  NotificationDetails _androidDetails({
    required int? unread,
    required bool quiet,
    required bool update,
    required String? group,
  }) => NotificationDetails(
    android: AndroidNotificationDetails(
      quiet ? quietChannelId : messageChannelId,
      quiet ? quietChannelName : messageChannelName,
      channelDescription: quiet
          ? quietChannelDescription
          : messageChannelDescription,
      icon: 'ic_notification',
      importance: quiet ? Importance.low : Importance.high,
      priority: quiet ? Priority.low : Priority.high,
      visibility: NotificationVisibility.private,
      groupKey: group,
      groupAlertBehavior: GroupAlertBehavior.children,
      onlyAlertOnce: update || quiet,
      number: unread,
      subText: unread != null && unread > 1
          ? localize('{count} unread').replaceAll('{count}', '$unread')
          : null,
    ),
  );

  NotificationDetails _darwinDetails(String payload) {
    String? thread;
    try {
      thread = (jsonDecode(payload) as Map)['serverId'] as String?;
    } catch (_) {}
    final details = DarwinNotificationDetails(threadIdentifier: thread);
    return NotificationDetails(iOS: details, macOS: details);
  }

  static LinuxNotificationDetails _defaultLinuxDetails() =>
      linuxMessageNotificationDetails(
        iconPath: linuxAppIconPath(),
        desktopEntry: linuxDesktopEntryId(),
      );

  bool receiveWindowsActivation(Uri uri) =>
      _platform == TargetPlatform.windows && _windows.receiveLink(uri);
}

class LiveNotice {
  const LiveNotice({
    required this.id,
    required this.unread,
    required this.quiet,
    required this.title,
    required this.body,
  });
  final int id, unread;
  final bool quiet;
  final String title, body;
}

String linuxEscapeMarkup(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');
