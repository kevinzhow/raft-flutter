// The Applications app editor (Web SettingsPanel.tsx IntegrationsSection
// `showRegisterDrawer`): one modal for registering and editing an app, with the
// Profile / Login with Raft / App permissions / Webhook / Distribution / Danger
// zone sections. State, API calls and the one-time secret flow live here; the
// presentation is raft_ui's RaftConnectedAppEditorCard.
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/app_private_network_access.dart';
import '../data/app_private_network_access_controller.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import '../platform/content_links.dart';
import '../platform/file_selection.dart';
import 'app_card_buttons.dart';
import 'app_notifications_catalog.dart';
import 'app_permission_updates.dart';
import 'app_private_network_section.dart';
import 'app_setup.dart';
import 'connected_app_prompt_text_panel.dart';
import 'integrations_views.dart';
import 'management_support.dart';
import 'second_factor_step_up.dart';

/// The one-time client secret the page keeps (Web `createdSecret` /
/// `createdSecretClientId` / `secretCopied`), shown in the editor strip while
/// it is open and under the filters otherwise.
class ConnectedAppSecret {
  const ConnectedAppSecret(this.clientId, this.value, {this.copied = false});
  final String clientId, value;
  final bool copied;
  ConnectedAppSecret copy({bool? copied}) =>
      ConnectedAppSecret(clientId, value, copied: copied ?? this.copied);
}

const _identityScopes = ['openid', 'profile', 'identity'];
const _optionalIdentityScopes = ['email'];
const _directoryScopes = ['agent:read'];
const _inboundScopes = ['agent:event:write', 'agent:notification:write'];

/// `DeclaredScopesPicker.updateScope`: identity first, then the optional and
/// agent scopes in catalog order.
List<String> toggleDeclaredScope(Iterable<String> value, String scope) {
  if (_identityScopes.contains(scope)) return [..._identityScopes];
  final next = {..._identityScopes, ...value};
  if (!next.add(scope)) next.remove(scope);
  return [
    ..._identityScopes,
    for (final s in [
      ..._optionalIdentityScopes,
      ..._directoryScopes,
      ..._inboundScopes,
    ])
      if (next.contains(s)) s,
  ];
}

/// `toggleAppNotificationGroup`: unchecking a group drops its events.
({List<String> groups, List<String> events}) toggleNotificationGroup(
  List<String> groups,
  List<String> events,
  String group,
  bool checked,
) {
  final nextGroups = checked
      ? [...groups, group]
      : [
          for (final g in groups)
            if (g != group) g,
        ];
  final nextEvents = checked
      ? events
      : [
          for (final e in events)
            if (!(appNotificationEventGroups[e] ?? const <String>[]).contains(
              group,
            ))
              e,
        ];
  return _sortedSelection(nextGroups, nextEvents);
}

({List<String> groups, List<String> events}) _sortedSelection(
  List<String> groups,
  List<String> events,
) => (
  groups: [
    for (final g in appNotificationGroups)
      if (groups.contains(g)) g,
  ],
  events: [
    for (final e in appNotificationEventGroups.keys)
      if (events.contains(e)) e,
  ],
);

class ConnectedAppEditor extends StatefulWidget {
  const ConnectedAppEditor({
    super.key,
    required this.controller,
    required this.secret,
    required this.onSaved,
    required this.onClose,
    required this.onDenied,
    this.onUpdated,
    this.onOpenInstalledApp,
    this.app,
    this.promptTextConsent,
  });
  final WorkspaceController controller;

  /// The app being edited; null registers a new one.
  final Map<String, dynamic>? app;
  final Future<bool>? promptTextConsent;
  final ValueNotifier<ConnectedAppSecret?> secret;

  /// An app was created / changed / deleted: reload the lists. [created] is the
  /// new app's record on registration (the host opens My apps).
  final Future<void> Function({Map<String, dynamic>? created}) onSaved;
  final ValueChanged<Map<String, dynamic>>? onUpdated;
  final VoidCallback onClose;
  final VoidCallback? onOpenInstalledApp;

  /// A 401/403 on a mutation: the host drops its private rows and returns true.
  final bool Function(Object error) onDenied;
  @override
  State<ConnectedAppEditor> createState() => _ConnectedAppEditorState();
}

class _ConnectedAppEditorState extends State<ConnectedAppEditor> {
  WorkspaceController get w => widget.controller;
  late final int generation = w.client.generation;
  Map<String, dynamic>? editing;
  final name = TextEditingController(),
      clientId = TextEditingController(),
      description = TextEditingController(),
      whenToUse = TextEditingController(),
      homepage = TextEditingController(),
      returnUrl = TextEditingController(),
      manifest = TextEditingController(),
      setupUrl = TextEditingController(),
      setupDescription = TextEditingController(),
      endpoint = TextEditingController();
  String category = 'Other';
  bool setupRequired = false, enableBot = false;
  List<String> scopes = [..._identityScopes];
  List<String> groups = [], events = [];
  Map<String, dynamic>? notifications;
  bool notificationsLoading = false, configOpen = false;

  /// Web ConnectedAppShareLinks (server v1.24 `/share-links`): one link per
  /// target server slug, listed by the slug as typed; the URL of a new link
  /// is shown once.
  List<Map<String, dynamic>> shareLinks = [];
  final shareTarget = TextEditingController();
  final shareTargetFocus = FocusNode();
  ({String linkId, String slug, String url})? shareCreated;
  bool shareLoading = false, shareCopied = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Clears when the target is edited and on the next create.
  String? shareTargetError;
  bool submitting = false, logoUploading = false, regenerating = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- error clears when the next save or guarded action starts or a confirm dialog retries; webhookSecret is a one-time value cleared on disable and with the editor.
  String? savingId, error, webhookBusy, webhookSecret;
  bool webhookSecretCopied = false;
  Timer? shareCopyReset, secretCopyReset;

  /// Card buttons for the App being edited (Web `useOwnServerCardButtons`):
  /// its section shows once a view is read.
  CardButtonsLoader? cardButtons;

  /// Private network access for an App made on this Server (Web
  /// `useAppPrivateNetworkAccess`): shown once a view is read.
  late final AppPrivateNetworkAccessController privateNetwork =
      AppPrivateNetworkAccessController(
        client: w.client,
        stepUp: (request, {required reason, required accepts}) =>
            withSecondFactorStepUp(
              context,
              w.client,
              request,
              reason: reason,
              accepts: accepts,
            ),
      );
  VoidCallback? _stopPrivateNetworkWorkspace;
  Object? _privateNetworkScope, _privateNetworkReloadKey;
  late int _privateNetworkAuthGeneration = w.client.authenticationGeneration;
  bool _privateNetworkEnded = false;
  bool _quietPrivateNetworkSync = false;

  bool get live => mounted && generation == w.client.generation;
  String get base => '/integrations/clients/${editing?['id']}';
  String tr(String s) => raftText(context, s);

  /// Web `err.response?.data?.error || formatMessage(fallback)`; the English
  /// source string, localized by the banner.
  String failure(Object e, String fallback) =>
      userErrorText(e, fallback: fallback, where: 'connected app editor');

  @override
  void initState() {
    super.initState();
    final app = widget.app;
    if (app != null) {
      editing = app;
      fill(app);
      unawaited(loadShare());
      // A revisit paints the last accepted App Notifications settings and
      // revalidates in place (never the one-time signing secret).
      final cached = readPageSnapshot(w, _notificationsKey(app))?['data'];
      if (cached is Map<String, dynamic>) applyNotifications(cached);
      unawaited(loadNotifications(quiet: cached is Map<String, dynamic>));
      final id = app['id'];
      if (id is String) {
        cardButtons = CardButtonsLoader(w, id)..addListener(refresh);
        unawaited(cardButtons!.load());
      }
    }
    w.addListener(_syncPrivateNetwork);
    _stopPrivateNetworkWorkspace = w.client.whenWorkspaceEnds(
      _endPrivateNetworkWorkspace,
    );
    _syncPrivateNetwork(quiet: true);
    privateNetwork.addListener(_refreshPrivateNetwork);
    for (final c in [
      name,
      clientId,
      description,
      whenToUse,
      homepage,
      returnUrl,
      manifest,
      setupUrl,
      shareTarget,
    ]) {
      c.addListener(refresh);
    }
    widget.secret.addListener(refresh);
  }

  void refresh() {
    if (mounted) setState(() {});
  }

  void _refreshPrivateNetwork() {
    if (!_quietPrivateNetworkSync) refresh();
  }

  void _endPrivateNetworkWorkspace() {
    _privateNetworkEnded = true;
    _privateNetworkScope = null;
    _privateNetworkReloadKey = null;
    privateNetwork.updateIdentity(
      client: w.client,
      appId: null,
      server: '',
      account: '',
      role: '',
    );
  }

  void _syncPrivateNetwork({bool quiet = false}) {
    final app = editing;
    final rawId = app?['id'];
    final active =
        !_privateNetworkEnded &&
        live &&
        w.client.authenticationGeneration == _privateNetworkAuthGeneration;
    final appId = active && rawId is String && rawId.isNotEmpty ? rawId : null;
    final server = w.server?.id ?? '';
    final account = w.client.user?.id ?? '';
    final role = w.server?.string('role') ?? '';
    final scope = (
      w.client,
      appId,
      server,
      account,
      role,
      w.client.authenticationGeneration,
    );
    final reloadKey = appId == null
        ? null
        : (
            app!['appType'],
            app['publishStatus'],
            app['agentManifestUrl'],
            app['homepageUrl'],
            app['returnUrl'],
            app['enabled'],
            app['isActive'],
          );
    final changed =
        scope != _privateNetworkScope || reloadKey != _privateNetworkReloadKey;
    _privateNetworkScope = scope;
    _privateNetworkReloadKey = reloadKey;
    _quietPrivateNetworkSync = quiet;
    try {
      privateNetwork.updateIdentity(
        client: w.client,
        appId: appId,
        server: server,
        account: account,
        role: role,
      );
    } finally {
      _quietPrivateNetworkSync = false;
    }
    if (appId != null && changed) unawaited(privateNetwork.load());
  }

  @override
  void didUpdateWidget(ConnectedAppEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller.removeListener(_syncPrivateNetwork);
      _stopPrivateNetworkWorkspace?.call();
      _privateNetworkEnded = false;
      _privateNetworkAuthGeneration = w.client.authenticationGeneration;
      w.addListener(_syncPrivateNetwork);
      _stopPrivateNetworkWorkspace = w.client.whenWorkspaceEnds(
        _endPrivateNetworkWorkspace,
      );
    }
    _syncPrivateNetwork(quiet: true);
  }

  @override
  void dispose() {
    w.removeListener(_syncPrivateNetwork);
    _stopPrivateNetworkWorkspace?.call();
    privateNetwork
      ..removeListener(_refreshPrivateNetwork)
      ..dispose();
    shareCopyReset?.cancel();
    secretCopyReset?.cancel();
    cardButtons?.dispose();
    shareTargetFocus.dispose();
    widget.secret.removeListener(refresh);
    for (final c in [
      name,
      clientId,
      description,
      whenToUse,
      homepage,
      returnUrl,
      manifest,
      setupUrl,
      setupDescription,
      endpoint,
      shareTarget,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void fill(Map<String, dynamic> app) {
    name.text = '${app['name'] ?? ''}';
    clientId.text = '${app['clientId'] ?? ''}';
    description.text = '${app['description'] ?? ''}';
    whenToUse.text = '${app['whenToUse'] ?? ''}';
    homepage.text = '${app['homepageUrl'] ?? ''}';
    returnUrl.text = '${app['returnUrl'] ?? ''}';
    manifest.text = '${app['agentManifestUrl'] ?? ''}';
    setupUrl.text = '${app['setupUrl'] ?? ''}';
    setupDescription.text = '${app['setupDescription'] ?? ''}';
    setupRequired = hasAppSetup(app);
    enableBot = app['enableBot'] == true;
    scopes = declaredIntegrationScopes(app['allowedScopes']);
    category = integrationCategoryLabel(app['category'] as String?);
  }

  Future<void> loadShare() async {
    setState(() => shareLoading = true);
    try {
      final data = await w.client.get('$base/share-links');
      if (live) {
        shareLinks = data is Map && data['links'] is List
            ? managementRows(data['links'])
            : [];
      }
    } on RaftApiException catch (e) {
      if (live && e.status != 404) {
        error = failure(e, 'Failed to load private share link');
      }
    } finally {
      if (live) setState(() => shareLoading = false);
    }
  }

  String _notificationsKey(Map<String, dynamic> app) =>
      'integrations:app-notifications:${app['id']}';

  /// The accepted settings without anything secret: the signing secret is only
  /// ever shown once, from the save/rotate answer.
  Map<String, dynamic> _withoutSecrets(Map<String, dynamic> data) => {
    ...data,
    'webhook': {
      for (final entry in managementMap(data['webhook']).entries)
        if (!entry.key.toLowerCase().contains('secret')) entry.key: entry.value,
    },
  };

  /// [quiet] revalidates settings already on screen: no loading state, and a
  /// draft in progress is not overwritten.
  Future<void> loadNotifications({bool quiet = false}) async {
    final identity = pageIdentity(w);
    if (!quiet) setState(() => notificationsLoading = true);
    try {
      final data = await w.client.get('$base/app-notifications');
      if (data is! Map ||
          data['current_groups'] is! List ||
          data['current_events'] is! List) {
        throw StateError('Invalid App Notifications settings response');
      }
      if (!live) return;
      final accepted = managementMap(data);
      final draft =
          quiet &&
          (requestChanged ||
              configOpen !=
                  (managementMap(notifications?['webhook'])['enabled'] ==
                      true) ||
              endpoint.text !=
                  '${managementMap(notifications?['webhook'])['endpoint_url'] ?? ''}');
      if (draft) {
        notifications = accepted;
      } else {
        applyNotifications(accepted);
      }
      final app = editing;
      if (app != null) {
        writePageSnapshot(w, _notificationsKey(app), identity, {
          'data': _withoutSecrets(accepted),
        });
      }
    } catch (e) {
      if (live && !(quiet && notifications != null)) {
        error = failure(e, 'Failed to load App Notifications settings');
      }
    } finally {
      if (live) setState(() => notificationsLoading = false);
    }
  }

  void applyNotifications(Map<String, dynamic> data) {
    notifications = data;
    configOpen = managementMap(data['webhook'])['enabled'] == true;
    final pending = data['pending_revision'];
    final requested = pending is Map
        ? pending
        : {'groups': data['current_groups'], 'events': data['current_events']};
    final selection = _sortedSelection(
      managementStrings(requested['groups']),
      managementStrings(requested['events']),
    );
    groups = selection.groups;
    events = selection.events;
    endpoint.text = '${managementMap(data['webhook'])['endpoint_url'] ?? ''}';
  }

  bool get requestChanged {
    final state = notifications;
    if (state == null) return groups.isNotEmpty || events.isNotEmpty;
    final pending = state['pending_revision'];
    final requested = pending is Map
        ? pending
        : {
            'groups': state['current_groups'],
            'events': state['current_events'],
          };
    return managementStrings(requested['groups']).join('\u0000') !=
            groups.join('\u0000') ||
        managementStrings(requested['events']).join('\u0000') !=
            events.join('\u0000');
  }

  Future<void> savePermissions(String id) => w.client.request(
    'PUT',
    '/integrations/clients/$id/app-notifications/permissions',
    data: {'groups': groups, 'events': events},
  );

  Map<String, dynamic> payload() {
    Object? value(TextEditingController c) => c.text.isEmpty ? null : c.text;
    final editedClientId = clientId.text.trim();
    return {
      'name': name.text,
      if (clientIdEditable && editedClientId.isNotEmpty)
        'clientId': editedClientId,
      'description': value(description),
      'whenToUse': value(whenToUse),
      'homepageUrl': value(homepage),
      'returnUrl': value(returnUrl),
      'agentManifestUrl': value(manifest),
      'setupUrl': setupRequired ? setupUrl.text : null,
      'setupDescription': setupRequired ? setupDescription.text : null,
      'allowedScopes': scopes,
      'category': category,
      'enableBot': enableBot,
    };
  }

  bool get whenToUseTooLong => isAppWhenToUseTooLong(whenToUse.text);

  Future<void> save() async {
    if (submitting) return;
    if (whenToUseTooLong) {
      setState(
        () => error = raftFormat(
          context,
          'Use no more than {limit} characters before saving.',
          {'limit': appWhenToUseMaxCodePoints},
        ),
      );
      return;
    }
    if (setupRequired) {
      try {
        if (normalizeAppSetupUrl(setupUrl.text) == null) {
          throw const FormatException('missing setup URL');
        }
      } on FormatException {
        setState(
          () => error = tr(
            'Enter an HTTPS setup URL (loopback HTTP is allowed for local development).',
          ),
        );
        return;
      }
    }
    setState(() {
      submitting = true;
      savingId = editing?['id'] as String?;
      error = null;
    });
    final isNew = editing == null;
    try {
      if (!isNew) {
        final updated = await w.client.patch(base, data: payload());
        if (!live) return;
        final previous = editing!;
        editing = {...previous, ...managementMap(updated)};
        _syncPrivateNetwork();
        widget.onUpdated?.call(editing!);
        if (notifications != null && requestChanged) {
          await savePermissions('${editing!['id']}');
        }
        if (live) widget.onClose();
      } else {
        final data = <String, dynamic>{
          for (final e in payload().entries)
            if (e.value != null) e.key: e.value,
        };
        if (clientId.text.isNotEmpty) data['clientId'] = clientId.text;
        // A new app's first secret: "Verify it's you" first (Web
        // IntegrationsSection, reason secret).
        final created = managementMap(
          await withSecondFactorStepUp(
            context,
            w.client,
            () => w.client.post('/integrations/clients', data: data),
            reason: StepUpReason.secret,
          ),
        );
        if (!live) return;
        final client = managementMap(created['client']);
        final secret = created['clientSecret'];
        if (secret is String) {
          widget.secret.value = ConnectedAppSecret('${client['id']}', secret);
        }
        if (requestChanged) await savePermissions('${client['id']}');
        if (!live) return;
        widget.onClose();
        await widget.onSaved(created: client);
      }
    } catch (e) {
      if (isSecondFactorStepUpCancelled(e)) {
        // Closed "Verify it's you": nothing was created, no error.
      } else if (live && widget.onDenied(e)) {
        widget.onClose();
      } else if (live) {
        error = failure(
          e,
          isNew ? 'Failed to create app' : 'Failed to update app',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          submitting = false;
          savingId = null;
        });
      }
    }
  }

  Future<T?> guarded<T>(
    Future<T> Function() action,
    String fallback, {
    void Function(bool busy)? busy,
  }) async {
    busy?.call(true);
    if (mounted) setState(() => error = null);
    try {
      return await action();
    } on SecondFactorStepUpCancelled {
      return null;
    } catch (e) {
      if (live && widget.onDenied(e)) {
        widget.onClose();
      } else if (live) {
        setState(() => error = failure(e, fallback));
      }
      return null;
    } finally {
      busy?.call(false);
      if (mounted) setState(() {});
    }
  }

  Future<void> copy(String value, {required void Function() done}) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) setState(done);
  }

  Future<void> uploadLogo() async {
    final file = await selectImage(
      typeGroup: const XTypeGroup(
        label: 'App logo',
        extensions: ['jpg', 'jpeg', 'png', 'gif', 'webp'],
        mimeTypes: ['image/jpeg', 'image/png', 'image/gif', 'image/webp'],
        uniformTypeIdentifiers: ['public.image'],
      ),
    );
    if (file == null || !live) return;
    final bytes = await file.readAsBytes();
    if (!live) return;
    await guarded(
      () async {
        final mime = {
          'jpg': 'image/jpeg',
          'jpeg': 'image/jpeg',
          'png': 'image/png',
          'gif': 'image/gif',
          'webp': 'image/webp',
        }[file.name.split('.').last.toLowerCase()];
        final updated = await w.client.post(
          '$base/logo',
          data: FormData.fromMap({
            'logo': MultipartFile.fromBytes(
              bytes,
              filename: file.name,
              contentType: mime == null ? null : DioMediaType.parse(mime),
            ),
          }),
        );
        if (live) {
          editing = managementMap(updated);
          _syncPrivateNetwork();
          await widget.onSaved();
        }
      },
      'Failed to upload app logo',
      busy: (b) => logoUploading = b,
    );
  }

  Future<void> clearLogo() => guarded(
    () async {
      final updated = await w.client.delete('$base/logo');
      if (live) {
        editing = managementMap(updated);
        _syncPrivateNetwork();
        await widget.onSaved();
      }
    },
    'Failed to reset app logo',
    busy: (b) => logoUploading = b,
  );

  /// Web `normalizeShareTargetSlug`: the slug as the server stores it, or
  /// null when it is not slug-shaped (`^[a-z][a-z0-9-]*$`).
  static String? normalizeShareTargetSlug(String raw) {
    final slug = raw.trim().toLowerCase();
    return RegExp(r'^[a-z][a-z0-9-]*$').hasMatch(slug) ? slug : null;
  }

  Future<void> createShare() async {
    if (shareLoading) return;
    final slug = normalizeShareTargetSlug(shareTarget.text);
    if (slug == null) {
      setState(
        () => shareTargetError = 'Enter a server slug: lowercase letters, digits and hyphens, starting with a letter.',
      );
      return;
    }
    await guarded(
      () async {
        final data = managementMap(
          await w.client.post(
            '$base/share-links',
            data: {'targetServerSlug': slug},
          ),
        );
        if (!live) return;
        if (data['client'] is Map) {
          editing = managementMap(data['client']);
          _syncPrivateNetwork();
        }
        final link = managementMap(data['link']);
        final target = '${link['targetServerSlug'] ?? slug}';
        // The new link replaces this target's previous one.
        shareLinks = [
          link,
          for (final other in shareLinks)
            if (other['targetServerSlug'] != link['targetServerSlug']) other,
        ];
        shareCreated = (
          linkId: '${link['id']}',
          slug: target,
          url:
              '${ContentLinks.originFor(w.client.origin).origin}/integration-invites/${Uri.encodeComponent('${data['token']}')}',
        );
        shareCopied = false;
        shareTarget.clear();
        shareTargetError = null;
      },
      'Failed to create private share link',
      busy: (b) => shareLoading = b,
    );
  }

  Future<void> revokeShare(Map<String, dynamic> link) => guarded(
    () async {
      final id = '${link['id']}';
      await w.client.delete('$base/share-links/${Uri.encodeComponent(id)}');
      if (live) {
        shareLinks = [
          for (final other in shareLinks)
            if ('${other['id']}' != id) other,
        ];
        if (shareCreated?.linkId == id) {
          shareCreated = null;
          shareCopied = false;
        }
      }
    },
    'Failed to revoke private share link',
    busy: (b) => shareLoading = b,
  );

  Future<void> requestPublish() async {
    final id = '${editing!['id']}';
    await guarded(
      () async {
        await w.client.patch(base, data: payload());
        final updated = await w.client.post('$base/request-publish');
        if (live) {
          editing = managementMap(updated);
          _syncPrivateNetwork();
          await widget.onSaved();
        }
      },
      'Failed to request marketplace publish',
      busy: (b) => savingId = b ? id : null,
    );
  }

  Future<void> withdrawPublish() async {
    final app = editing;
    if (app == null || savingId != null || !live) return;
    final id = '${app['id']}';
    await guarded(
      () async {
        final updated = managementMap(
          await w.client.post('$base/withdraw-publish'),
        );
        if (!live) return;
        if (updated['id'] != id || updated['publishStatus'] != 'private') {
          throw const FormatException('Invalid publish withdrawal response');
        }
        editing = updated;
        _syncPrivateNetwork();
        final onUpdated = widget.onUpdated;
        if (onUpdated == null) {
          await widget.onSaved();
        } else {
          onUpdated(updated);
        }
        if (live) unawaited(loadShare());
      },
      'Failed to withdraw the publish request',
      busy: (working) => savingId = working ? id : null,
    );
  }

  Future<void> confirmRegenerate() async {
    final app = editing!;
    final confirmed = await RaftConfirmDialog.show(
      context,
      RaftConfirmDialog(
        title: raftFormat(context, 'Regenerate client secret for {name}?', {
          'name': app['name'],
        }),
        content: RaftInlineCodeMessage(
          prefix: tr('The existing client secret for '),
          code: '${app['clientId']}',
          suffix: tr(
            ' will stop working immediately. The new secret is shown once after regeneration.',
          ),
        ),
        confirmLabel: tr('Regenerate'),
        cancelLabel: tr('Cancel'),
        loadingLabel: tr('Regenerating...'),
        confirmGlyph: RaftGlyph.alertTriangle,
        confirmVariant: RaftButtonRecipeVariant.primary,
        confirmKey: const ValueKey(
          'connected-app-regenerate-secret-confirm-button',
        ),
        onConfirm: () async {
          regenerating = true;
          // A retry from the confirm dialog: the earlier failure is over.
          error = null;
          try {
            final data = managementMap(
              await withSecondFactorStepUp(
                context,
                w.client,
                () => w.client.post('$base/regenerate-secret'),
                reason: StepUpReason.secret,
              ),
            );
            if (!live) return;
            editing = managementMap(data['client']);
            _syncPrivateNetwork();
            widget.secret.value = ConnectedAppSecret(
              '${editing!['id']}',
              '${data['clientSecret']}',
            );
            await widget.onSaved();
          } on SecondFactorStepUpCancelled {
            // Closed "Verify it's you": the old secret stays.
          } catch (e) {
            error = failure(e, 'Failed to regenerate client secret');
            rethrow;
          } finally {
            regenerating = false;
          }
        },
      ),
    );
    if (confirmed == true && mounted) setState(() {});
  }

  Future<void> confirmOffline() async {
    final app = editing!;
    await RaftConfirmDialog.show(
      context,
      RaftConfirmDialog(
        title: raftFormat(context, 'Request offline review for {name}?', {
          'name': app['name'],
        }),
        content: RaftInlineCodeMessage(
          prefix: tr(
            'App Admin must approve before this app is removed from the public marketplace. Until then ',
          ),
          code: '${app['clientId']}',
          suffix: tr(
            ' stays listed, installable, and usable by existing connections. If approved, the source Server keeps its installation and access. Other Servers lose their installations, and their grants and tokens are revoked.',
          ),
        ),
        confirmLabel: raftTextZh(context, 'Request', '申请'),
        loadingLabel: tr('Requesting...'),
        confirmGlyph: RaftGlyph.upload,
        confirmVariant: RaftButtonRecipeVariant.warning,
        onConfirm: () async {
          error = null;
          try {
            final updated = await w.client.post('$base/request-unpublish');
            if (live) {
              editing = managementMap(updated);
              _syncPrivateNetwork();
              await widget.onSaved();
            }
          } catch (e) {
            error = failure(e, 'Failed to request marketplace offline review');
            rethrow;
          }
        },
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> confirmDelete() async {
    final app = editing!;
    final deleted = await RaftConfirmDialog.show(
      context,
      RaftConfirmDialog(
        title: raftFormat(context, 'Delete {name}?', {'name': app['name']}),
        content: RaftInlineCodeMessage(
          prefix: tr(
            "This permanently deletes the app's OAuth client, secret, and all grants. Any existing Login with Raft setup using ",
          ),
          code: '${app['clientId']}',
          suffix: tr(
            " will stop working. If this app was privately shared, every server that installed it will lose access too. This can't be undone.",
          ),
        ),
        confirmLabel: tr('Delete app'),
        cancelLabel: tr('Cancel'),
        loadingLabel: tr('Deleting...'),
        confirmGlyph: RaftGlyph.trash2,
        confirmKey: const ValueKey('connected-app-delete-confirm-button'),
        onConfirm: () async {
          await w.client.delete(base);
          if (live) await widget.onSaved();
        },
      ),
    );
    if (deleted == true && mounted) widget.onClose();
  }

  Future<void> saveEndpoint() async {
    await guarded(
      () async {
        if (configOpen) {
          final data = managementMap(
            await w.client.request(
              'PUT',
              '$base/app-notifications/webhook',
              data: {'endpointUrl': endpoint.text},
            ),
          );
          webhookSecret = data['signing_secret'] as String?;
        } else {
          await w.client.delete('$base/app-notifications/webhook');
          webhookSecret = null;
        }
        webhookSecretCopied = false;
        await loadNotifications();
      },
      configOpen
          ? 'Failed to save App Notifications endpoint'
          : 'Failed to disable App Notifications endpoint',
      busy: (b) => webhookBusy = b ? 'endpoint' : null,
    );
  }

  Future<void> confirmRotateSecret() async {
    await RaftConfirmDialog.show(
      context,
      RaftConfirmDialog(
        title: tr('Rotate signing secret?'),
        message: tr(
          'The current signing secret will stop working immediately, so your app must switch to the new one to keep verifying events. The new secret is shown once after rotating.',
        ),
        confirmLabel: tr('Rotate secret'),
        loadingLabel: tr('Rotating...'),
        confirmGlyph: RaftGlyph.alertTriangle,
        confirmVariant: RaftButtonRecipeVariant.warning,
        confirmKey: const ValueKey('app-notifications-rotate-secret-confirm'),
        onConfirm: rotateSecret,
      ),
    );
  }

  Future<void> rotateSecret() async {
    await guarded(
      () async {
        final data = managementMap(
          await withSecondFactorStepUp(
            context,
            w.client,
            () =>
                w.client.post('$base/app-notifications/webhook/rotate-secret'),
            reason: StepUpReason.secret,
          ),
        );
        webhookSecret = data['signing_secret'] as String?;
        webhookSecretCopied = false;
        await loadNotifications();
      },
      'Failed to rotate App Notifications secret',
      busy: (b) => webhookBusy = b ? 'rotate' : null,
    );
  }

  String groupLabel(String group) =>
      tr(appNotificationGroupLabels[group] ?? group);

  String permissionLabel(String group) => group == 'agent_reminder_write'
      ? groupLabel(group)
      : raftFormat(context, '{resource} · read', {
          'resource': groupLabel(group),
        });

  static const _groupSummaries = <String, String>{
    'server': 'Server information',
    'agent': 'Directory, profiles, and status',
    'channel': 'Public channel information',
    'computer': 'Status and version',
    'agent_reminder_write': 'Write due reminders (official apps only)',
  };

  String? get publishStatus => editing?['publishStatus'] as String?;

  bool get clientIdEditable =>
      editing != null &&
      editing?['official'] != true &&
      (publishStatus == 'private' || publishStatus == 'rejected');

  @override
  Widget build(BuildContext context) {
    final app = editing;
    final status = publishStatus;
    final secret = widget.secret.value;
    final profileComplete =
        name.text.trim().isNotEmpty &&
        description.text.trim().isNotEmpty &&
        homepage.text.trim().isNotEmpty;
    final loginStatus = returnUrl.text.trim().isNotEmpty
        ? (app != null ? 'OAuth ready' : 'Ready to save')
        : 'Not configured (optional)';
    final webhook = managementMap(notifications?['webhook']);
    final notificationsStatus = notificationsLoading
        ? 'Loading'
        : app == null
        ? 'Save app first'
        : webhook['enabled'] == true
        ? 'Enabled'
        : configOpen
        ? 'Setup'
        : 'Off';
    final distribution = switch (status) {
      null => 'Available after save',
      'publish_requested' || 'in_review' => 'Review pending',
      'unpublish_requested' => 'Offline pending',
      'published' => 'Published',
      'rejected' => 'Rejected',
      _ => 'Private',
    };
    final sections = [
      RaftAppEditorSection(
        id: 'profile',
        title: 'Profile',
        description: 'Public identity and Marketplace-facing metadata.',
        status: tr(profileComplete ? 'Complete' : 'Needs details'),
        child: profile(),
      ),
      RaftAppEditorSection(
        id: 'login',
        title: 'Login with Raft',
        description: 'Authorized by the user at login.',
        status: tr(loginStatus),
        child: login(),
      ),
      RaftAppEditorSection(
        id: 'setup',
        title: 'Installation setup',
        description: 'Tell installers where to connect an external account or configure your App.',
        status: tr(setupRequired ? 'Setup required' : 'No setup required'),
        child: RaftAppSetupFields(
          required: setupRequired,
          url: setupUrl,
          description: setupDescription,
          onRequiredChanged: (v) => setState(() => setupRequired = v),
        ),
      ),
      RaftAppEditorSection(
        id: 'permissions',
        title: 'App permissions',
        description: 'Approved by a Server admin at installation. The app accesses data directly.',
        status: raftFormat(context, '{count} permissions selected', {
          'count': groups.length,
        }),
        child: permissions(),
      ),
      RaftAppEditorSection(
        id: 'notifications',
        title: 'Webhook',
        experimentalBadge: true,
        description: 'Deliver subscribed events to the app.',
        status: tr(notificationsStatus),
        child: webhookSection(),
      ),
      if (app != null) ...[
        if (privateNetwork.view case final AppPrivateNetworkAccess view)
          RaftAppEditorSection(
            id: 'private-network',
            title: 'Private network access',
            description: "Lets agents reach this App at a private address, such as one on Tailscale. It works only on self-hosted Computers whose Owner is an owner or admin of this server. Set the Owner on the Computer's page.",
            status: appPrivateNetworkStatusLabel(context, view.state),
            child: AppPrivateNetworkSection(controller: privateNetwork),
          ),
        if ((cardButtons, cardButtons?.read) case (
          final loader?,
          final CardButtonsView read,
        ))
          RaftAppEditorSection(
            id: 'card-buttons',
            title: 'Card buttons',
            description: '',
            status: tr(cardButtonsStatus(read)),
            child: AppCardButtons(
              loader: loader,
              frame: CardButtonsFrame.editor,
              appName: '${app['name'] ?? ''}',
              serverName: w.server?.name ?? '',
            ),
          ),
        RaftAppEditorSection(
          id: 'distribution',
          title: 'Distribution',
          description:
              'Private sharing, Marketplace review, and publication state.',
          status: tr(distribution),
          child: distributionSection(),
        ),
        RaftAppEditorSection(
          id: 'danger',
          title: 'Danger zone',
          description: 'Credential rotation, offline review, and deletion stay separate from routine configuration.',
          status: tr('Restricted'),
          child: dangerSection(),
        ),
      ],
    ];
    final showSecret = secret != null;
    return RaftConnectedAppEditorCard(
      formTitle: app == null
          ? raftTextZh(context, 'Create Raft app', '创建 Raft 应用')
          : raftFormat(context, 'Edit {name}', {'name': app['name']}),
      closeLabel: tr('Close app form'),
      onClose: widget.onClose,
      submitLabel: tr(
        submitting
            ? 'Saving…'
            : app == null
            ? 'Create'
            : 'Save',
      ),
      onSubmit:
          whenToUseTooLong ||
              submitting ||
              notificationsLoading ||
              savingId != null && savingId == '${app?['id']}'
          ? null
          : save,
      railLabel: 'App editor sections',
      banner: (error != null && error!.isNotEmpty) || showSecret
          ? RaftAppEditorStack(
              gap: RaftSpace.x2,
              children: [
                if (error != null && error!.isNotEmpty)
                  RaftConnectedAppsError(error!),
                if (showSecret)
                  RaftAppEditorSecretReveal(
                    secret: secret.value,
                    copied: secret.copied,
                    onCopy: () => copySecretToClipboard(secret),
                  ),
              ],
            )
          : null,
      sections: sections,
    );
  }

  Future<void> copySecretToClipboard(ConnectedAppSecret secret) async {
    await Clipboard.setData(ClipboardData(text: secret.value));
    widget.secret.value = secret.copy(copied: true);
    secretCopyReset?.cancel();
    secretCopyReset = Timer(const Duration(milliseconds: 1500), () {
      final current = widget.secret.value;
      if (current != null) widget.secret.value = current.copy(copied: false);
    });
  }

  Widget input(
    TextEditingController controller, {
    String? placeholder,
    bool mono = false,
    bool enabled = true,
    int? maxLength,
    Key? key,
  }) => RaftRecipeInput(
    fieldKey: key,
    controller: controller,
    placeholder: placeholder == null ? null : tr(placeholder),
    mono: mono,
    enabled: enabled,
    maxLength: maxLength,
  );

  Widget profile() {
    final app = editing;
    final initials = integrationInitials(
      name.text.isNotEmpty
          ? name.text
          : '${app?['name'] ?? app?['clientId'] ?? 'App'}',
    );
    final fields = [
      RaftAppEditorField(
        label: 'Logo',
        hint: app == null
            ? 'Create the app first, then upload a logo from Edit.'
            : null,
        child: RaftAppEditorLogoActions(
          initials: initials,
          logoUrl: app?['logoUrl'] as String?,
          actions: [
            if (app != null)
              RaftButton(
                label: tr(
                  logoUploading
                      ? 'Uploading…'
                      : app['logoUrl'] != null
                      ? 'Change'
                      : 'Upload',
                ),
                glyph: RaftGlyph.upload,
                uiSize: RaftButtonSize.md,
                uiVariant: RaftButtonVariant.standard,
                onPressed: logoUploading ? null : uploadLogo,
              ),
            if (app != null && app['logoUrl'] != null)
              RaftButton(
                label: tr('Reset'),
                uiSize: RaftButtonSize.md,
                uiVariant: RaftButtonVariant.ghost,
                onPressed: logoUploading ? null : clearLogo,
              ),
          ],
        ),
      ),
      RaftAppEditorField(
        label: 'App name',
        child: input(
          name,
          placeholder: 'db9 Cloud Drive',
          key: const ValueKey('connected-app-name'),
        ),
      ),
      RaftAppEditorFieldPair(
        first: RaftAppEditorField(
          label: 'Homepage URL',
          child: input(homepage, placeholder: 'https://example.com'),
        ),
        second: RaftAppEditorField(
          label: 'Category',
          child: RaftSelectField<String>(
            key: const ValueKey('connected-app-category'),
            value: category,
            label: 'App category',
            items: [
              for (final c in integrationCategories)
                RaftSelectItem(
                  value: c,
                  label: tr(integrationCategoryDisplay(c)),
                ),
            ],
            onChanged: (v) {
              if (v != null) setState(() => category = v);
            },
          ),
        ),
      ),
      RaftAppEditorField(
        label: 'Description',
        child: RaftTextarea(
          controller: description,
          hintText: tr('What this integration is for'),
          rows: 3,
          growsWithScale: true,
        ),
      ),
      RaftAppEditorField(
        label: 'Client ID',
        optional: app == null,
        hint: app == null
            ? 'Optional — auto-generated if left empty.'
            : clientIdEditable
            ? 'Changing it keeps the old ID working as an alias of this App.'
            : "A listed, official, or in-review App can't change its Client ID here.",
        child: input(
          clientId,
          placeholder: app == null ? 'optional; auto-generated if empty' : null,
          mono: true,
          enabled: app == null || clientIdEditable,
        ),
      ),
      RaftAppWhenToUseField(
        fieldKey: const ValueKey('connected-app-when-to-use'),
        countKey: const ValueKey('connected-app-when-to-use-count'),
        controller: whenToUse,
        onChanged: (_) => setState(() {}),
      ),
    ];
    if (app == null || widget.promptTextConsent == null) {
      return RaftAppEditorStack(gap: RaftSpace.x3, children: fields);
    }
    return FutureBuilder<bool>(
      future: widget.promptTextConsent,
      builder: (_, flag) => RaftAppEditorStack(
        gap: RaftSpace.x3,
        children: [
          if (flag.data == true)
            ConnectedAppPromptTextPanel(
              key: ValueKey(('developer', app['id'])),
              workspace: w,
              clientId: app['id'] as String,
              service: app['clientId'] as String?,
              published:
                  publishStatus == 'published' ||
                  publishStatus == 'unpublish_requested',
              onPendingText: (text) {
                if (name.text == (app['name'] ?? '')) name.text = text.name;
                if (description.text == (app['description'] ?? '')) {
                  description.text = text.description ?? '';
                }
                if (whenToUse.text == (app['whenToUse'] ?? '')) {
                  whenToUse.text = text.whenToUse ?? '';
                }
              },
              onConfirmed: () =>
                  unawaited(AppPermissionUpdates.of(w).refresh(changed: true)),
            ),
          ...fields,
        ],
      ),
    );
  }

  Widget login() => RaftAppEditorStack(
    children: [
      RaftAppEditorField(
        label: 'Return URL',
        child: input(
          returnUrl,
          placeholder: 'https://example.com/login/callback',
        ),
      ),
      RaftAppEditorField(
        label: 'Agent manifest URL',
        optional: true,
        child: input(
          manifest,
          placeholder:
              'https://example.com/.well-known/raft-agent-manifest.json',
        ),
      ),
      RaftDeclaredScopesPicker(
        value: {...scopes},
        onChanged: (scope) =>
            setState(() => scopes = toggleDeclaredScope(scopes, scope)),
        tooltips: {
          for (final e in integrationScopeCopy.entries) e.key: tr(e.value),
        },
        fixedIdentity: _identityScopes,
        optionalIdentity: _optionalIdentityScopes,
        agentMessaging: _inboundScopes,
        legacyAgentScopeNote: scopes.contains('agent:read')
            ? 'Existing agent:read login access is preserved. Configure App permissions separately.'
            : null,
        resourceNote: 'The user chooses the target agent when authorizing.',
      ),
    ],
  );

  Widget permissions() {
    final pending = notifications?['pending_revision'];
    final source = notifications?['source_installation'];
    final locked =
        notificationsLoading || (editing != null && notifications == null);
    final bot = managementMap(editing?['bot']);
    final handle = bot['handle'] as String?;
    final openInstalledApp = widget.onOpenInstalledApp;
    final tokens = RaftTokens.of(context);
    return RaftAppEditorStack(
      gap: RaftSpace.x3,
      children: [
        RaftAppPermissionsTable(
          enabled: !locked,
          rows: [
            for (final g in appNotificationGroups)
              RaftAppPermissionRow(
                id: g,
                label: appNotificationGroupLabels[g] ?? g,
                summary: _groupSummaries[g] ?? '',
                selected: groups.contains(g),
                accessLabel: permissionLabel(g),
                writeAccess: g == 'agent_reminder_write',
              ),
          ],
          onChanged: (id, on) => setState(() {
            final next = toggleNotificationGroup(groups, events, id, on);
            groups = next.groups;
            events = next.events;
          }),
        ),
        if (pending is Map)
          RaftAppEditorFootnote(
            raftFormat(
              context,
              'Revision {revision} is pending App Review. Current approved permissions remain active until review completes.',
              {'revision': pending['revision']},
            ),
            warning: true,
          ),
        if (source is Map) sourceInstallation(managementMap(source)),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: RaftSpace.x3),
          child: RaftSeparator(),
        ),
        RaftAppEditorStack(
          gap: RaftSpace.x5,
          children: [
            RaftCheckboxRow.caption(
              key: const ValueKey('connected-app-enable-bot'),
              title: tr('Post as the app'),
              description: tr(
                'Allow this app to post under its own name. A server admin must also add it during installation or from Installed apps before the app can get a key and post.',
              ),
              value: enableBot,
              onChanged: submitting
                  ? null
                  : (value) => setState(() => enableBot = value),
            ),
            if (editing?['enableBot'] == true &&
                enableBot &&
                handle != null &&
                openInstalledApp != null)
              Padding(
                key: const ValueKey('connected-app-bot-editor-hint'),
                padding: const EdgeInsetsDirectional.only(
                  start: RaftSpace.x4 + RaftSpace.x4,
                ),
                child: RaftCssText.rich(
                  TextSpan(
                    children: raftRichText(
                      context,
                      'Add @{handle} on this server → <link>Installed apps</link>',
                      {
                        'link': (label) => WidgetSpan(
                          alignment: PlaceholderAlignment.baseline,
                          baseline: TextBaseline.alphabetic,
                          child: RaftTextLink(
                            key: const ValueKey(
                              'connected-app-bot-editor-installed',
                            ),
                            label: label,
                            onPressed: openInstalledApp,
                            variant: RaftTextLinkVariant.strong,
                            scale: RaftTypeScale.footnote,
                          ),
                        ),
                      },
                      values: {'handle': handle},
                    ),
                  ),
                  style: tokens.scale(
                    RaftTypeScale.footnote,
                    color: tokens.ui.foregroundMuted,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget sourceInstallation(Map<String, dynamic> source) => RaftAppEditorPanel(
    title: 'Installation on this server',
    description: source['enabled'] != true
        ? 'App disabled'
        : source['status'] == 'suspended'
        ? 'Installation suspended'
        : 'Installed',
    child: RaftAppEditorStack(
      gap: RaftSpace.x2,
      children: [
        RaftAppEditorField(
          label: 'Installation ID',
          child: RaftAppEditorReadonlyInput(
            value: '${source['installation_id']}',
            label: 'Installation ID',
          ),
        ),
        RaftAppEditorFootnote(
          'Use this ID when requesting an installation token or configuring subscriptions.',
        ),
      ],
    ),
  );

  Widget statusBadge() {
    if (notificationsLoading) {
      return const RaftSettingsRecipeBadge(
        label: 'Loading',
        appearance: RaftBadgeRecipeAppearance.soft,
      );
    }
    final state = notifications;
    if (state?['pending_revision'] != null) {
      return const RaftSettingsRecipeBadge(
        label: 'Pending app review',
        appearance: RaftBadgeRecipeAppearance.soft,
        variant: RaftBadgeRecipeVariant.warning,
      );
    }
    if (managementStrings(state?['current_events']).isNotEmpty) {
      return const RaftSettingsRecipeBadge(
        label: 'Request approved',
        appearance: RaftBadgeRecipeAppearance.soft,
        variant: RaftBadgeRecipeVariant.success,
      );
    }
    return const RaftSettingsRecipeBadge(
      label: 'Disabled',
      appearance: RaftBadgeRecipeAppearance.soft,
      variant: RaftBadgeRecipeVariant.muted,
    );
  }

  Widget webhookSection() {
    final app = editing;
    final webhook = managementMap(notifications?['webhook']);
    final savedEnabled = webhook['enabled'] == true;
    final busy = webhookBusy != null;
    final locked =
        app == null || notificationsLoading || notifications == null || busy;
    final canSave = configOpen
        ? endpoint.text.trim().isNotEmpty &&
              (!savedEnabled || endpoint.text != webhook['endpoint_url'])
        : savedEnabled;
    final pending = notifications?['pending_revision'];
    return RaftAppEditorStack(
      gap: RaftSpace.x3,
      children: [
        RaftAppEditorPanel(
          title: 'Delivery',
          trailing: statusBadge(),
          inset: true,
          child: RaftAppEditorStack(
            gap: RaftSpace.x3,
            children: [
              RaftCheckboxRow.field(
                key: const ValueKey('app-notifications-enabled'),
                title: tr('Enable webhook'),
                description: app == null
                    ? tr('Save the app before enabling its webhook.')
                    : null,
                value: configOpen && app != null,
                onChanged: locked
                    ? null
                    : (enabled) => setState(() => configOpen = enabled),
              ),
              if (configOpen && app != null) ...[
                RaftAppEditorField(
                  label: 'HTTPS endpoint',
                  child: RaftRecipeInput(
                    controller: endpoint,
                    enabled: !busy,
                    mono: true,
                    placeholder: 'https://example.com/raft/events',
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                RaftAppEditorActionLine(
                  message: savedEnabled
                      ? raftFormat(context, 'Enabled · revision {revision}', {
                          'revision': webhook['config_revision'],
                        })
                      : tr('Enter an endpoint to finish enabling delivery.'),
                  actions: [
                    if (savedEnabled)
                      RaftSettingsRecipeButton(
                        label: webhookBusy == 'rotate'
                            ? 'Rotating...'
                            : 'Rotate secret',
                        glyph: RaftGlyph.rotateCw,
                        glyphSize: 13,
                        onPressed: busy ? null : confirmRotateSecret,
                      ),
                  ],
                ),
              ],
              if (webhookSecret != null)
                RaftAppEditorSigningSecret(
                  secret: webhookSecret!,
                  copied: webhookSecretCopied,
                  onCopy: () => copy(
                    webhookSecret!,
                    done: () => webhookSecretCopied = true,
                  ),
                ),
              if (!configOpen && savedEnabled)
                RaftAppEditorActionLine(
                  message: tr(
                    'Events keep going to this endpoint until you save.',
                  ),
                  actions: const [],
                ),
              if (app != null && (configOpen || savedEnabled))
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: RaftSettingsRecipeButton(
                    key: const ValueKey('app-notifications-save'),
                    label: webhookBusy == 'endpoint' ? 'Saving...' : 'Save',
                    variant: RaftButtonRecipeVariant.accent,
                    onPressed: locked || !canSave ? null : saveEndpoint,
                  ),
                ),
            ],
          ),
        ),
        if (configOpen && app != null)
          RaftAppEditorPanel(
            title: 'Webhook events',
            description: 'Choose events for the resources selected in App permissions. Each installation controls its subscriptions separately.',
            child: RaftAppEditorStack(
              gap: RaftSpace.x3,
              children: [
                for (final g in appNotificationGroups)
                  if (groups.contains(g)) ...eventGroup(g),
                if (groups.isEmpty)
                  RaftAppEditorCallout(
                    'No App permissions selected.',
                    bold: true,
                  ),
                if (pending is Map)
                  RaftAppEditorCallout(
                    raftFormat(
                      context,
                      'Revision {revision} is pending App Review. Current approved permissions remain active until review completes.',
                      {'revision': pending['revision']},
                    ),
                    tone: RaftAppEditorCalloutTone.warning,
                  ),
              ],
            ),
          ),
      ],
    );
  }

  List<Widget> eventGroup(String group) {
    final list = [
      for (final e in appNotificationEventGroups.entries)
        if (e.value.first == group) e,
    ];
    if (list.isEmpty) return const [];
    final locked = notificationsLoading || notifications == null;
    return [
      RaftAppEditorEventGroup(
        title: raftFormat(context, '{group} events', {
          'group': groupLabel(group),
        }),
        children: [
          for (final e in list)
            RaftAppEditorCheckTile(
              label: tr(appNotificationEventLabels[e.key] ?? e.key),
              caption: e.value.length > 1
                  ? tr('Requires agent + computer')
                  : null,
              value: events.contains(e.key),
              enabled: !locked && e.value.every(groups.contains),
              onChanged: (on) => setState(() {
                final next = on
                    ? [...events, e.key]
                    : [
                        for (final v in events)
                          if (v != e.key) v,
                      ];
                events = _sortedSelection(groups, next).events;
              }),
            ),
        ],
      ),
    ];
  }

  /// The server vouch of an App built here (Web AppServerVouchSwitch): on,
  /// every agent of this Server can use it with no one's approval, whoever
  /// made it. Owners and admins only. Added here, the App's details set it
  /// beside the agents it reaches, so this says so and opens them; otherwise
  /// the switch is here and acts when flipped (on asks the second step).
  Widget? serverVouch() {
    final app = editing;
    if (app == null ||
        app['appType'] != 'server_local' ||
        !w.can('manageExternalAuth')) {
      return null;
    }
    const title = 'All agents on this server can use it';
    final openDetails = widget.onOpenInstalledApp;
    if (app['installationId'] != null && openDetails != null) {
      return RaftAppEditorActionRow(
        key: const ValueKey('connected-app-server-vouch-moved'),
        title: title,
        description: 'Which agents can use it is set on this app’s details.',
        action: RaftSettingsRecipeButton(
          key: const ValueKey('connected-app-server-vouch-open-details'),
          label: 'Open details',
          onPressed: openDetails,
        ),
      );
    }
    return RaftAppEditorActionRow(
      key: const ValueKey('connected-app-server-vouch'),
      title: title,
      description: 'They get access without anyone approving each agent, even after whoever made the app leaves or stops being an admin. Turning this off stops new access only; access already given stays.',
      action: RaftSwitch(
        key: const ValueKey('connected-app-server-vouch-switch'),
        value: app['serverVouched'] == true,
        enabled: savingId == null,
        semanticLabel: tr(title),
        onChanged: setServerVouch,
      ),
    );
  }

  Future<void> setServerVouch(bool vouched) async {
    final app = editing;
    if (app == null || savingId != null || !live) return;
    final id = '${app['id']}';
    await guarded(
      () async {
        final updated = managementMap(
          await withSecondFactorStepUp(
            context,
            w.client,
            () => w.client.request(
              'PUT',
              '$base/server-vouch',
              data: {'vouched': vouched},
            ),
            reason: StepUpReason.agentAccess,
          ),
        );
        if (!live || editing?['id'] != id) return;
        editing = {...app, ...updated};
        _syncPrivateNetwork();
        widget.onUpdated?.call(editing!);
      },
      'Failed to update app',
      busy: (busy) => savingId = busy ? 'server-vouch' : null,
    );
  }

  Widget distributionSection() {
    final app = editing;
    final status = publishStatus;
    final hint = switch (status) {
      'publish_requested' || 'in_review' => 'Marketplace review is pending. You can edit this app while it waits, or withdraw the request.',
      'unpublish_requested' => 'Marketplace offline review is pending. The app stays listed and installable until App Admin approves removal. Approval preserves the source Server’s installation and access, but removes them on other Servers.',
      _ => null,
    };
    final shareable = status == 'private' || status == 'rejected';
    return RaftAppEditorStack(
      children: [
        ?serverVouch(),
        if (app == null)
          RaftAppEditorCallout(
            'Save the app before creating a share link or requesting Marketplace review.',
            bold: true,
          ),
        if (app != null && hint != null)
          RaftAppEditorCallout(hint, tone: RaftAppEditorCalloutTone.warning),
        if (status == 'publish_requested' || status == 'in_review')
          RaftAppEditorActionRow(
            title: 'Publish request',
            description: 'Withdrawing returns the app to private. Its registration, credentials and installations stay, and you can request review again later.',
            action: RaftSettingsRecipeButton(
              key: const ValueKey('connected-app-withdraw-publish-button'),
              label: 'Withdraw request',
              onPressed: savingId == null ? withdrawPublish : null,
            ),
          ),
        if (app != null && shareable) ...[
          RaftAppEditorStack(
            key: const ValueKey('connected-app-private-share-card'),
            gap: RaftSpace.x3,
            children: [
              const RaftAppEditorActionRow(
                title: 'Private share link',
                description: 'Let one other server install this app without listing it in the public marketplace. Each link works once, only on the server you name, for one of its owners or admins.',
              ),
              shareLinksControls(),
            ],
          ),
          RaftAppEditorActionRow(
            title: 'Marketplace publish request',
            description: 'Category and data access come from the app metadata and declared scopes above. Requesting review saves those changes first.',
            action: RaftSettingsRecipeButton(
              label: savingId == '${app['id']}'
                  ? 'Requesting…'
                  : 'Request publish',
              onPressed: whenToUseTooLong || savingId == '${app['id']}'
                  ? null
                  : requestPublish,
            ),
          ),
        ],
        if (status == 'published')
          RaftAppEditorCallout(
            'This app is published in the Marketplace. Offline approval preserves the source Server’s installation and access, but removes installations and access on other Servers.',
            tone: RaftAppEditorCalloutTone.success,
          ),
      ],
    );
  }

  /// Web ConnectedAppShareLinks: the target slug field with Create link, the
  /// one-time URL of the link just created, and a row per link with Revoke.
  Widget shareLinksControls() {
    final created = shareCreated;
    return Column(
      key: const ValueKey('connected-app-share-links'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x3,
      children: [
        RaftField(
          label: tr('Target server'),
          compact: true,
          hint: "The server's slug, from its address after /s/. Raft doesn't say whether that server exists, so check the slug: a link for the wrong one never works.",
          error: shareTargetError == null ? null : tr(shareTargetError!),
          child: Row(
            spacing: RaftSpace.x2,
            children: [
              Expanded(
                child: RaftTextInput(
                  key: const ValueKey('connected-app-share-target-input'),
                  controller: shareTarget,
                  focusNode: shareTargetFocus,
                  mono: true,
                  autocorrect: false,
                  hintText: 'server-slug',
                  invalid: shareTargetError != null,
                  semanticLabel: tr('Target server'),
                  onChanged: (_) {
                    if (shareTargetError != null) {
                      setState(() => shareTargetError = null);
                    }
                  },
                  onSubmitted: (_) => unawaited(createShare()),
                ),
              ),
              RaftSettingsRecipeButton(
                key: const ValueKey('connected-app-share-create-button'),
                label: shareLoading ? 'Working...' : 'Create link',
                size: RaftButtonRecipeSize.lg,
                onPressed: shareLoading || shareTarget.text.trim().isEmpty
                    ? null
                    : () {
                        shareTargetFocus.unfocus();
                        unawaited(createShare());
                      },
              ),
            ],
          ),
        ),
        if (created != null)
          Column(
            key: const ValueKey('connected-app-share-created'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x2,
            children: [
              RaftAppEditorFootnote(
                raftFormat(
                  context,
                  "Link for {slug}. Copy it now: it's shown only once.",
                  {'slug': created.slug},
                ),
              ),
              RaftAppEditorCopyRow(
                value: created.url,
                copied: shareCopied,
                label: 'Private share URL',
                onCopy: () {
                  copy(created.url, done: () => shareCopied = true);
                  shareCopyReset?.cancel();
                  shareCopyReset = Timer(
                    const Duration(milliseconds: 1500),
                    () => refreshCopied(),
                  );
                },
              ),
            ],
          ),
        if (shareLinks.isNotEmpty)
          RaftListRowGroup(
            key: const ValueKey('connected-app-share-link-list'),
            children: [for (final link in shareLinks) shareLinkRow(link)],
          ),
      ],
    );
  }

  Widget shareLinkRow(Map<String, dynamic> link) {
    final slug = '${link['targetServerSlug'] ?? ''}';
    final expires = DateTime.tryParse('${link['expiresAt'] ?? ''}');
    return RaftListRow(
      key: ValueKey('connected-app-share-link-row-${link['id']}'),
      variant: RaftListRowVariant.plain,
      interactive: false,
      children: [
        RaftListRowBody(
          children: [
            RaftListRowTitle(slug),
            RaftListRowDescription(
              raftFormat(context, 'Expires {when}', {
                'when': expires == null
                    ? tr('never')
                    : DateFormat.yMd(
                        Localizations.localeOf(context).toLanguageTag(),
                      ).format(expires.toLocal()),
              }),
            ),
          ],
        ),
        RaftSettingsRecipeButton(
          label: 'Revoke',
          variant: RaftButtonRecipeVariant.ghost,
          semanticLabel: raftFormat(context, 'Revoke the link for {slug}', {
            'slug': slug,
          }),
          onPressed: shareLoading ? null : () => unawaited(revokeShare(link)),
        ),
      ],
    );
  }

  void refreshCopied() {
    if (mounted) setState(() => shareCopied = false);
  }

  Widget dangerSection() {
    final app = editing;
    if (app == null) {
      return RaftAppEditorFootnote(
        'Save the app before lifecycle or credential actions become available.',
      );
    }
    final status = publishStatus;
    return RaftAppEditorStack(
      children: [
        RaftAppEditorActionRow(
          title: 'Client secret',
          description: 'Regenerating invalidates the previous secret for this app. The new secret is shown once.',
          action: RaftSettingsRecipeButton(
            key: const ValueKey('connected-app-regenerate-secret-button'),
            label: regenerating
                ? 'Regenerating...'
                : 'Regenerate client secret',
            variant: RaftButtonRecipeVariant.warning,
            onPressed: submitting || regenerating ? null : confirmRegenerate,
          ),
        ),
        if (status == 'published')
          RaftAppEditorActionRow(
            title: 'Marketplace lifecycle',
            description: 'Requesting offline review keeps the app live until App Admin approves removal.',
            action: RaftSettingsRecipeButton(
              label: 'Request offline review',
              onPressed: confirmOffline,
            ),
          ),
        if (const {
          'private',
          'publish_requested',
          'in_review',
          'rejected',
        }.contains(status))
          RaftAppEditorActionRow(
            key: const ValueKey('connected-app-delete-card'),
            title: 'Delete app',
            description: 'Permanently deletes this app registration and its current credentials.',
            action: RaftSettingsRecipeButton(
              label: 'Delete app',
              glyph: RaftGlyph.trash2,
              glyphSize: RaftSpace.x4,
              variant: RaftButtonRecipeVariant.danger,
              onPressed: confirmDelete,
            ),
          ),
      ],
    );
  }
}
