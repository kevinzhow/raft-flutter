import 'dart:async';

import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/managed_mcp_apps.dart';
import '../data/mcp_account_model.dart';
import '../data/mcp_account_model_read.dart';
import '../data/mcp_agent_accounts.dart' show McpAccountKind;
import '../data/workspace_controller.dart';
import '../platform/file_selection.dart';
import 'app_remove_lines.dart' show McpAppRemoveFacts;
import 'integrations_views.dart'
    show
        integrationCategories,
        integrationCategoryDisplay,
        integrationInitials,
        showAppRemoveConfirm;
import 'management_support.dart';
import 'mcp_app_connections.dart';
import 'mcp_app_server.dart';
import 'mcp_model_accounts_section.dart';

class McpAppEditor extends StatefulWidget {
  const McpAppEditor({
    super.key,
    required this.controller,
    required this.appId,
    required this.onClose,
    required this.onChanged,
    required this.onBrowse,
  });

  final WorkspaceController controller;
  final String? appId;
  final VoidCallback onClose, onChanged, onBrowse;

  @override
  State<McpAppEditor> createState() => _McpAppEditorState();
}

class _McpAppEditorState extends ManagementState<McpAppEditor> {
  @override
  WorkspaceController get w => widget.controller;
  late final api = ManagedMcpAppsApi(w.client);
  late final modelApi = McpAccountModelApi(w.client);
  McpModelReadController<McpModelAccountsView>? _model;
  late final String scope;
  ManagedMcpApp? app;
  bool canEdit = false;
  final name = TextEditingController();
  final description = TextEditingController();
  final homepage = TextEditingController();
  final whenToUse = TextEditingController();
  final server = McpServerDraft();
  String? category;

  bool get live => mounted && authority == scope;
  bool get manageable =>
      live &&
      w.can('manageIntegrations') &&
      (app?.canManage ?? widget.appId == null);

  @override
  void initState() {
    super.initState();
    scope = authority;
    canEdit = w.can('manageIntegrations');
    if (widget.appId case final id?) _startModel(id);
    startManagement();
  }

  /// Reads the MCP account model for [appId] while its Server flag is on
  /// (Web `useMcpModelRead`), replacing the older connections section.
  void _startModel(String appId) {
    if (_model != null) {
      unawaited(_model!.update(key: appId));
      return;
    }
    _model = McpModelReadController<McpModelAccountsView>(
      client: w.client,
      serverId: w.server?.id ?? '',
      key: appId,
      fetcher: () => modelApi.fetchAccounts(appId),
    )..addListener(_modelChanged);
    unawaited(_model!.start());
  }

  void _modelChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _model?.removeListener(_modelChanged);
    _model?.dispose();
    name.dispose();
    description.dispose();
    homepage.dispose();
    whenToUse.dispose();
    server.dispose();
    super.dispose();
  }

  @override
  void clearData() {
    app = null;
    canEdit = false;
    for (final field in [name, description, homepage, whenToUse]) {
      field.clear();
    }
    category = null;
    server.reset(null);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {}

  @override
  Future<void> loadData(int request, int generation) async {
    final id = app?.id ?? widget.appId;
    if (id == null || !live) return;
    final loaded = ManagedMcpApp(
      await api.request('GET', ManagedMcpAppsApi.app(id)),
    );
    if (live && accepts(generation, request)) _apply(loaded);
  }

  void _apply(ManagedMcpApp next) {
    app = next;
    canEdit = next.canManage;
    name.text = next.name;
    description.text = '${next.profile['description'] ?? ''}';
    homepage.text = '${next.profile['homepageUrl'] ?? ''}';
    whenToUse.text = '${next.profile['whenToUse'] ?? ''}';
    category = next.profile['category'] as String?;
    server.reset(next);
    _startModel(next.id);
  }

  Future<McpJson> mutate(
    String method,
    String path, {
    Object? data,
    McpJson? query,
  }) async {
    if (!manageable) {
      throw const RaftUserError('The active server changed. Reopen this form.');
    }
    return api.request(method, path, data: data, query: query);
  }

  String? _optional(String text) => text.trim().isEmpty ? null : text.trim();
  McpJson get profile => {
    'name': name.text.trim(),
    'description': _optional(description.text),
    'homepageUrl': _optional(homepage.text),
    'category': category,
    'whenToUse': _optional(whenToUse.text),
  };

  Future<void> save() => run(() async {
    if (name.text.trim().isEmpty) {
      throw const RaftUserError('Give the App a name.');
    }
    final current = app;
    final payload = {'profile': profile, ...server.saveFields(current)};
    final next = ManagedMcpApp(
      await mutate(
        current == null ? 'POST' : 'PATCH',
        current == null ? '/mcp/apps' : ManagedMcpAppsApi.app(current.id),
        data: payload,
      ),
    );
    if (!mounted || !live) return;
    setState(() => _apply(next));
    widget.onChanged();
    showRaftToast(
      context,
      current != null
          ? 'Saved.'
          : next.auth == McpAuthKind.none
          ? 'App added. Its tools are ready for Agents.'
          : 'App added. Add a connection so Agents can use it.',
      tone: RaftToastRecipeTone.success,
    );
  }, refresh: false);

  Future<void> refreshTools() => run(() async {
    final path = ManagedMcpAppsApi.app(app!.id);
    final updated = await mutate('POST', '$path/refresh');
    if (!live) return;
    setState(() => app = ManagedMcpApp(updated));
    widget.onChanged();
  }, refresh: false);

  Future<void> reloadConnections() async {
    final current = app;
    if (current == null || !live) return;
    final next = ManagedMcpApp(
      await api.request('GET', ManagedMcpAppsApi.app(current.id)),
    );
    if (!live) return;
    setState(() => app = next);
    widget.onChanged();
  }

  Future<void> logo({bool reset = false}) => run(() async {
    final path = '${ManagedMcpAppsApi.app(app!.id)}/logo';
    final McpJson updated;
    if (reset) {
      updated = await mutate('DELETE', path);
    } else {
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
      updated = await mutate(
        'POST',
        path,
        data: FormData.fromMap({
          'logo': MultipartFile.fromBytes(bytes, filename: file.name),
        }),
      );
    }
    if (!live) return;
    setState(() => app = ManagedMcpApp(updated));
    widget.onChanged();
  }, refresh: false);

  /// An App added from Raft's list is removed from this Server, in an
  /// installed App's words (Web McpAppDangerZone: `source.kind ===
  /// "template"` goes through AppRemoveDialog with `mcpAppRemoveLines`). One
  /// connected by its URL keeps Delete, as an App built here does.
  bool get _fromRaftList => app?.source['kind'] == 'template';

  /// What removing it takes with it, as the confirmation reads it. A
  /// connection with no owner kind is a shared one, as older servers send.
  McpAppRemoveFacts _removeFacts(ManagedMcpApp current) {
    final personal = current.connections
        .where((account) => account.kind == McpAccountKind.personal)
        .length;
    return McpAppRemoveFacts(
      name: current.name,
      sharedAccounts: current.connections.length - personal,
      personalAccounts: personal,
    );
  }

  Future<void> deleteApp() async {
    final current = app!;
    final removed = _fromRaftList
        ? await _confirmRemove(current)
        : await confirm(
            raftFormat(context, 'Delete {name}?', {'name': current.name}),
            'Removes the App, its connections and their sign-ins. Agents lose its tools.',
            () async {
              await mutate('DELETE', ManagedMcpAppsApi.app(current.id));
            },
            submit: 'Delete app',
            destructive: true,
          );
    if (removed && live) {
      widget.onChanged();
      widget.onClose();
    }
  }

  /// "Remove {app} from {server}?" with one bullet per thing removing it
  /// does, the same confirmation an installed App's details open. True once
  /// the server has removed it.
  Future<bool> _confirmRemove(ManagedMcpApp current) async {
    final generation = w.client.generation;
    var removed = false;
    final ok = await showAppRemoveConfirm(
      context,
      workspace: w,
      identity: scope,
      appName: current.name,
      serverName: w.server?.name ?? '',
      // No `watch`: the editor reads nothing while this covers it, so the
      // bullets have nothing to follow.
      facts: () => _removeFacts(current),
      onConfirm: () async {
        if (!manageable || !accepts(generation)) return;
        try {
          await mutate('DELETE', ManagedMcpAppsApi.app(current.id));
        } catch (error) {
          if (!live || !accepts(generation)) return;
          // The role was revoked under it: the editor drops its data and the
          // confirmation closes with nothing done.
          if (invalidateDeniedMutation(error)) return;
          // Web ConfirmDialog: it stays open with the server's words.
          rethrow;
        }
        if (!live || !accepts(generation)) return;
        removed = true;
      },
    );
    return ok == true && removed;
  }

  @override
  Widget build(BuildContext context) {
    final current = app;
    final pending = current == null && widget.appId != null && loading;
    const saveFirst = RaftBanner(
      description: 'Save the app first.',
      status: RaftBannerRecipeStatus.info,
      size: RaftBannerRecipeSize.sm,
    );
    const saveAppFirst = 'Save app first';
    return RaftConnectedAppEditorCard(
      key: ValueKey(('mcp-app-editor', current?.id)),
      formTitle: pending
          ? ''
          : current == null
          ? raftText(context, 'New custom MCP app')
          : current.name,
      closeLabel: raftText(context, 'Close app form'),
      onClose: widget.onClose,
      submitLabel: raftText(
        context,
        busy
            ? 'Saving…'
            : current == null
            ? 'Add app'
            : 'Save',
      ),
      onSubmit:
          canEdit &&
              (current != null || widget.appId == null) &&
              !pending &&
              !busy &&
              !server.probing &&
              !isAppWhenToUseTooLong(whenToUse.text)
          ? save
          : null,
      banner: error == null
          ? null
          : RaftBanner(description: error!, size: RaftBannerRecipeSize.sm),
      body: pending
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: RaftSpace.x4),
              child: RaftAppEditorFootnote('Loading'),
            )
          : null,
      sections: [
        RaftAppEditorSection(
          id: 'profile',
          title: 'Profile',
          description: '',
          status: raftText(
            context,
            name.text.trim().isEmpty || description.text.trim().isEmpty
                ? 'Needs details'
                : 'Complete',
          ),
          child: _profile(current),
        ),
        RaftAppEditorSection(
          id: 'mcp_server',
          title: 'MCP server',
          description: '',
          status: _serverStatus(current),
          child: McpAppServerSection(
            draft: server,
            app: current,
            // `view ? Facts : appId ? null : Create`: a failed read of an
            // existing App leaves the section empty, never the create form.
            isNew: widget.appId == null,
            canEdit: canEdit,
            busy: busy,
            onChanged: () => setState(() {}),
            onProbe: (endpoint) =>
                mutate('POST', '/mcp/probe', data: {'endpointUrl': endpoint}),
            onRefresh: refreshTools,
            onBrowse: widget.onBrowse,
          ),
        ),
        RaftAppEditorSection(
          id: 'connections',
          title: 'Connections',
          description: '',
          status: current == null
              ? raftText(context, saveAppFirst)
              : current.auth == McpAuthKind.none
              ? raftText(context, 'Not needed')
              : _plural(
                  current.connections.length,
                  '{count} connection',
                  '{count} connections',
                ),
          child: current == null
              ? saveFirst
              : switch (_model?.read) {
                  McpModelReadReady<McpModelAccountsView>(:final data) =>
                    McpModelAccountsSection(
                      key: ValueKey(('mcp-model-accounts', current.id)),
                      workspace: w,
                      api: modelApi,
                      appId: current.id,
                      appName: current.name,
                      view: data,
                      headerNames: current.headerNames,
                      onReload: () async => _model?.reload(),
                    ),
                  McpModelReadError<McpModelAccountsView>() => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RaftBanner(
                        key: const ValueKey('mcp-model-load-failed'),
                        description: raftText(
                          context,
                          "Couldn't load the accounts.",
                        ),
                        status: RaftBannerRecipeStatus.warning,
                        size: RaftBannerRecipeSize.sm,
                      ),
                      const SizedBox(height: RaftSpace.x2),
                      RaftButton(
                        key: const ValueKey('mcp-model-load-retry'),
                        label: raftText(context, 'Retry'),
                        tone: RaftButtonRecipeVariant.outline,
                        size: RaftButtonRecipeSize.md,
                        onPressed: () => _model?.reload(),
                      ),
                    ],
                  ),
                  McpModelReadOff<McpModelAccountsView>() ||
                  null => McpAppConnections(
                    key: ValueKey(current.id),
                    app: current,
                    workspace: w,
                    onReload: reloadConnections,
                  ),
                  McpModelReadLoading<McpModelAccountsView>() =>
                    const SizedBox.shrink(),
                },
        ),
        RaftAppEditorSection(
          id: 'agents',
          title: 'Agents',
          description: '',
          status: current == null
              ? raftText(context, saveAppFirst)
              : _plural(
                  (current.agents['total'] as num? ?? 0).toInt(),
                  '{count} agent',
                  '{count} agents',
                ),
          child: current == null
              ? saveFirst
              : McpAppAgentSummary(current.agents, auth: current.auth),
        ),
        if (current != null) ...[
          RaftAppEditorSection(
            id: 'distribution',
            title: 'Distribution',
            description: '',
            status: raftText(context, 'Private'),
            child: RaftAppEditorActionRow(
              title: 'Marketplace publish request',
              description: "Publishing MCP Apps to the Marketplace isn't available yet. This App stays private to this server.",
              action: RaftButton(
                label: 'Request publish',
                uiVariant: RaftButtonVariant.standard,
                onPressed: null,
              ),
            ),
          ),
          if (canEdit)
            RaftAppEditorSection(
              id: 'danger',
              title: 'Danger zone',
              description: 'Deleting the App removes it for every Agent.',
              status: raftText(context, 'Restricted'),
              // The row translates its own copy, so the English stays here
              // and only the two it fills in come in formatted.
              child: RaftAppEditorActionRow(
                title: _fromRaftList
                    ? raftFormat(context, 'Remove from {server}', {
                        'server': w.server?.name ?? '',
                      })
                    : 'Delete app',
                description: _fromRaftList
                    ? (current.connections.isEmpty
                          ? 'Agents can’t use it anymore. You can add it again later.'
                          : 'Agents can’t use it anymore, and its accounts are disconnected. You can add it again later.')
                    : 'Removes the App, its connections and their sign-ins. Agents lose its tools.',
                action: RaftButton(
                  key: const ValueKey('mcp-app-delete'),
                  label: _fromRaftList
                      ? raftFormat(context, 'Remove {app}', {
                          'app': current.name,
                        })
                      : 'Delete',
                  glyph: _fromRaftList ? null : RaftGlyph.trash2,
                  uiVariant: RaftButtonVariant.danger,
                  onPressed: busy ? null : deleteApp,
                ),
              ),
            ),
        ],
      ],
    );
  }

  String _plural(int count, String one, String other) =>
      raftFormat(context, count == 1 ? one : other, {'count': count});

  /// McpAppEditor.tsx `sectionStatus.mcp_server`: a saved App reports its
  /// server's health; a new one reports what validating the URL found.
  String _serverStatus(ManagedMcpApp? current) {
    if (current != null) {
      return raftText(context, switch (mcpObject(
        current.server['health'],
      )['status']) {
        'reachable' => 'Reachable',
        'unreachable' => 'Unreachable',
        _ => 'Not checked yet',
      });
    }
    final probe = server.probe;
    if (probe == null) return raftText(context, 'Not validated');
    return switch (probe['outcome']) {
      'ready' => _plural(
        (mcpObject(probe['tools'])['count'] as num? ?? 0).toInt(),
        '{count} tool',
        '{count} tools',
      ),
      'oauth' => raftText(context, 'OAuth sign-in'),
      'headers' => raftText(context, 'API key'),
      _ => raftText(context, 'Unreachable'),
    };
  }

  Widget _profile(ManagedMcpApp? current) {
    final logoUrl = current?.profile['logoUrl'] as String?;
    // McpAppProfileSection is a fragment: its rows sit in FormSection's own
    // `gap-(--field-gap)` (12), not the editor's default 16.
    return RaftAppEditorStack(
      gap: RaftSpace.x3,
      children: [
        RaftAppProfileGrid(
          logo: RaftAppEditorField(
            label: 'Logo',
            compact: true,
            hint: current == null
                ? 'Create the app first, then upload a logo from Edit.'
                : null,
            child: RaftAppProfileLogo(
              initials: integrationInitials(
                name.text.isEmpty ? current?.id ?? 'new-mcp-app' : name.text,
              ),
              logoUrl: logoUrl,
              actions: [
                if (current != null && canEdit)
                  RaftButton(
                    label: logoUrl == null ? 'Upload' : 'Change',
                    glyph: RaftGlyph.upload,
                    // McpAppProfileSection.tsx: a plain <Button>, which is
                    // raft-ui's outline default, not the accent CTA.
                    uiVariant: RaftButtonVariant.standard,
                    onPressed: busy ? null : () => logo(),
                  ),
                if (logoUrl != null && canEdit)
                  RaftButton(
                    label: 'Reset',
                    uiVariant: RaftButtonVariant.ghost,
                    onPressed: busy ? null : () => logo(reset: true),
                  ),
              ],
            ),
          ),
          fields: RaftAppEditorStack(
            gap: RaftSpace.x3,
            children: [
              _input(
                'mcp-profile-name',
                'App name',
                name,
                'Internal Wiki',
                required: true,
              ),
              _input(
                'mcp-profile-homepage',
                'Homepage URL',
                homepage,
                'https://example.com',
                optional: true,
              ),
              RaftAppEditorField(
                label: 'Category',
                optional: true,
                compact: true,
                child: RaftSelectField<String>(
                  value: category,
                  label: 'App category',
                  placeholder: raftText(context, 'Category'),
                  items: [
                    for (final value in integrationCategories)
                      RaftSelectItem(
                        value: value,
                        label: integrationCategoryDisplay(value),
                      ),
                  ],
                  onChanged: canEdit
                      ? (value) => setState(() => category = value)
                      : null,
                ),
              ),
            ],
          ),
        ),
        RaftAppEditorField(
          label: 'Description',
          optional: true,
          compact: true,
          child: RaftTextarea(
            fieldKey: const ValueKey('mcp-profile-description'),
            controller: description,
            enabled: canEdit && !busy,
            rows: 3,
            hintText: raftText(context, 'What Agents can do with this App.'),
            onChanged: (_) => setState(() {}),
          ),
        ),
        if (canEdit)
          RaftAppWhenToUseField(
            fieldKey: const ValueKey('mcp-profile-when-to-use'),
            controller: whenToUse,
            enabled: !busy,
            onChanged: (_) => setState(() {}),
          ),
      ],
    );
  }

  Widget _input(
    String key,
    String label,
    TextEditingController field,
    String? hint, {
    bool optional = false,
    bool required = false,
  }) => RaftAppEditorField(
    label: label,
    required: required,
    optional: optional,
    compact: true,
    child: RaftRecipeInput(
      fieldKey: ValueKey(key),
      controller: field,
      enabled: canEdit && !busy,
      placeholder: hint == null ? null : raftText(context, hint),
      onChanged: (_) => setState(() {}),
    ),
  );
}
