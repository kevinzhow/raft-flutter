import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_client/raft_client.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/device_preferences.dart';
import '../data/resource_snapshot_cache.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import 'second_factor_step_up.dart';

Map<String, dynamic> managementMap(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : {};
List<Map<String, dynamic>> managementRows(dynamic value) => value is List
    ? value.whereType<Map>().map((v) => Map<String, dynamic>.from(v)).toList()
    : [];
List<String> managementStrings(dynamic value) =>
    value is List ? value.whereType<String>().toList() : [];
String? managementHttpUrl(String value) {
  if (value.isEmpty) return null;
  final uri = Uri.tryParse(value);
  return uri != null &&
          (uri.scheme == 'https' || uri.scheme == 'http') &&
          uri.host.isNotEmpty
      ? null
      : 'Enter a complete HTTP or HTTPS address.';
}

Future<void> managementLaunch(String value) async {
  final uri = Uri.tryParse(value);
  if (uri == null ||
      !['http', 'https'].contains(uri.scheme) ||
      uri.host.isEmpty ||
      !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    throw StateError('Could not open this address.');
  }
}

String pageIdentity(WorkspaceController w) =>
    '${w.client.generation}|${w.client.user?.id}|${w.server?.id}|${w.server?.string("role")}';

Map<String, Object?>? readPageSnapshot(WorkspaceController w, String key) => w
    .resourceSnapshots
    .read<FieldSnapshot>('page:$key', pageIdentity(w))
    ?.fields;

void writePageSnapshot(
  WorkspaceController w,
  String key,
  String identity,
  Map<String, Object?> fields,
) {
  if (identity != pageIdentity(w)) return;
  w.resourceSnapshots.write(
    'page:$key',
    FieldSnapshot(identity: identity, fields: fields),
  );
}

List<Object?> _flagMemoryScope(WorkspaceController w) => [
  w.client.origin,
  w.client.user?.id,
  w.server?.id,
  w.server?.string('role'),
];

bool? cachedServerFlag(WorkspaceController w, String key) =>
    readPageSnapshot(w, 'flag:$key')?['enabled'] as bool? ??
    (w.server == null || w.client.user == null
        ? null
        : FeatureFlagMemory.read(_flagMemoryScope(w), key));

void rememberServerFlag(
  WorkspaceController w,
  String key,
  bool enabled,
  String identity,
) {
  if (identity != pageIdentity(w)) return;
  writePageSnapshot(w, 'flag:$key', identity, {'enabled': enabled});
  FeatureFlagMemory.write(_flagMemoryScope(w), {key: enabled});
}

abstract class ManagementState<T extends StatefulWidget> extends State<T>
    with WidgetsBindingObserver {
  WorkspaceController get w;
  bool loading = true, busy = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when a load succeeds, an action starts, the account or workspace authority changes; a load failure keeps the accepted data and stays until the next reload.
  String? error;
  int _request = 0;
  String? _authority;
  WorkspaceController? _listenedController;
  String? _operationAuthority;
  String get authority => pageIdentity(w);
  bool get hasAcceptedData => _accepted;
  Future<void> loadData(int request, int generation);
  void clearData();
  bool deniesLoad(Object failure) =>
      failure is RaftApiException && [401, 403].contains(failure.status);

  String? get snapshotKey => null;

  String get snapshotIdentity => authority;

  Map<String, Object?> captureSnapshot() => const {};

  bool restoreSnapshot(Map<String, Object?> fields) => true;

  bool _accepted = false;
  int? _loadingRequest;
  String? get _snapshotSection {
    final key = snapshotKey;
    return key == null ? null : 'management:$key';
  }

  bool _restoreSnapshot() {
    final section = _snapshotSection;
    if (section == null) return false;
    final snapshot = w.resourceSnapshots.read<FieldSnapshot>(
      section,
      snapshotIdentity,
    );
    if (snapshot == null) return false;
    if (!restoreSnapshot(snapshot.fields)) {
      w.resourceSnapshots.remove(section);
      clearData();
      return false;
    }
    _accepted = true;
    loading = false;
    return true;
  }

  void saveSnapshot() {
    final section = _snapshotSection;
    if (section == null || !_accepted || _authority != authority) return;
    w.resourceSnapshots.write(
      section,
      FieldSnapshot(identity: snapshotIdentity, fields: captureSnapshot()),
    );
  }

  void _dropSnapshot() {
    _accepted = false;
    final section = _snapshotSection;
    if (section != null) w.resourceSnapshots.remove(section);
  }

  String? _sectionInUse;

  void startManagement() {
    _authority = authority;
    WidgetsBinding.instance.addObserver(this);
    _listenedController = w;
    w.addListener(_workspaceChanged);
    _sectionInUse = _snapshotSection;
    _restoreSnapshot();
    reload();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) reload();
  }

  void _workspaceChanged() {
    if (_authority == authority) return;
    _authority = authority;
    _request++;
    final moved = _snapshotSection != _sectionInUse;
    _sectionInUse = _snapshotSection;
    if (!moved) _dropSnapshot();
    clearData();
    _accepted = false;
    final restored = moved && _restoreSnapshot();
    if (mounted) {
      setState(() {
        error = null;
        loading = !restored;
      });
      reload();
    }
  }

  void rebindManagementController() {
    if (identical(_listenedController, w)) return;
    _listenedController?.removeListener(_workspaceChanged);
    _listenedController = w;
    w.addListener(_workspaceChanged);
    _authority = authority;
    ++_request;
    _accepted = false;
    clearData();
    loading = true;
    error = null;
    _sectionInUse = _snapshotSection;
    _restoreSnapshot();
    reload();
  }

  void refreshAuthority() => _workspaceChanged();

  void revalidateAuthority() {
    if (_authority == authority) return;
    _authority = authority;
    _request++;
    if (mounted) reload();
  }

  Future<void> reload() async {
    final request = ++_request, generation = w.client.generation;
    final before = _accepted && snapshotKey != null ? captureSnapshot() : null;
    _loadingRequest = request;
    try {
      await loadData(request, generation);
      if (!mounted ||
          request != _request ||
          generation != w.client.generation) {
        return;
      }
      if (before != null) {
        restoreSnapshot(stableFields(before, captureSnapshot()));
      }
      setState(() {
        loading = false;
        error = null;
      });
      _accepted = true;
      saveSnapshot();
    } catch (e) {
      if (mounted && request == _request && generation == w.client.generation) {
        if (deniesLoad(e)) {
          _dropSnapshot();
          clearData();
        }
        setState(() {
          loading = false;
          error = userErrorText(e, where: 'management load');
        });
      }
    } finally {
      if (_loadingRequest == request) _loadingRequest = null;
    }
  }

  bool accepts(int generation, [int? request]) =>
      mounted &&
      generation == w.client.generation &&
      _authority == authority &&
      (request == null || request == _request);
  Future<void> run(
    Future<void> Function() action, {
    bool refresh = true,

    String? fallback,
  }) async {
    if (busy) return;
    final generation = w.client.generation, sourceAuthority = authority;
    _operationAuthority = sourceAuthority;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
      if (accepts(generation) && authority == sourceAuthority) {
        if (refresh) {
          await reload();
        } else {
          saveSnapshot();
        }
      }
    } catch (e) {
      if (isSecondFactorStepUpCancelled(e)) return;
      if (accepts(generation) && authority == sourceAuthority) {
        invalidateDeniedMutation(e);
        setState(
          () => error = userErrorText(
            e,
            fallback: fallback,
            where: 'management action',
          ),
        );
      }
    } finally {
      _operationAuthority = null;
      if (mounted) setState(() => busy = false);
    }
  }

  bool invalidateDeniedMutation(Object error) {
    if (error is! RaftApiException || ![401, 403].contains(error.status)) {
      return false;
    }
    _request++;
    _dropSnapshot();
    clearData();
    if (mounted) {
      setState(() {
        loading = false;
        this.error = userErrorText(error, where: 'management denied');
      });
    }
    return true;
  }

  Future<V?> scopedDialog<V>(
    Widget Function(BuildContext) builder, {
    bool form = false,
  }) => _scopedRoute<V>(builder, raft: false, form: form);

  Future<V?> scopedRaftModal<V>(
    Widget Function(BuildContext) builder, {
    bool form = false,
    bool formDismissible = true,
    double dialogMaxWidth = 560,
  }) => _scopedRoute<V>(
    builder,
    raft: true,
    form: form,
    formDismissible: formDismissible,
    dialogMaxWidth: dialogMaxWidth,
  );

  Future<V?> _scopedRoute<V>(
    Widget Function(BuildContext) builder, {
    required bool raft,
    required bool form,
    bool formDismissible = true,
    double dialogMaxWidth = 560,
  }) async {
    final sourceAuthority = _operationAuthority ?? authority;
    if (!mounted || sourceAuthority != authority) return null;
    BuildContext? routeContext;
    void dismissOnScopeChange() {
      if (sourceAuthority == authority) return;
      final current = routeContext;
      if (current != null && current.mounted) {
        final route = ModalRoute.of(current);
        if (route != null && route.isActive) {
          Navigator.of(current).removeRoute(route);
        }
      }
    }

    w.addListener(dismissOnScopeChange);
    try {
      Widget scoped(BuildContext context) {
        routeContext = context;
        if (sourceAuthority != authority) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            dismissOnScopeChange();
          });
          return const SizedBox.shrink();
        }
        return builder(context);
      }

      if (form) {
        return await showRaftForm<V>(
          context,
          builder: scoped,
          dialogMaxWidth: dialogMaxWidth,
          dismissible: formDismissible,
          dragDismissible: formDismissible,
          guardUnsaved: formDismissible,
        );
      }
      return await (raft
          ? showRaftDialog<V>(context: context, modal: true, builder: scoped)
          : showRaftDialog<V>(
              context: context,
              barrierDismissible: false,
              builder: scoped,
            ));
    } finally {
      w.removeListener(dismissOnScopeChange);
    }
  }

  Future<void> launchManaged(String value) async {
    if (!mounted ||
        (_operationAuthority != null && _operationAuthority != authority)) {
      return;
    }
    await managementLaunch(value);
  }

  Future<bool> form(
    String title,
    List<RaftFormField> fields,
    Future<void> Function(Map<String, String>) save, {
    String submit = 'Save',
    String cancel = 'Cancel',
    String? description,
    bool destructive = false,
  }) async {
    final generation = w.client.generation, sourceAuthority = authority;
    return await scopedDialog<bool>(
          form: fields.isNotEmpty,
          (dialogContext) => RaftFormDialog(
            title: title,
            fields: fields,
            onSubmit: (values) async {
              if (!accepts(generation) || sourceAuthority != authority) {
                throw StateError(
                  'The active server changed. Reopen this form.',
                );
              }
              try {
                await save(values);
              } catch (e) {
                if (accepts(generation) &&
                    sourceAuthority == authority &&
                    invalidateDeniedMutation(e) &&
                    dialogContext.mounted) {
                  Navigator.of(dialogContext).pop(false);
                }
                rethrow;
              }
            },
            submitLabel: submit,
            cancelLabel: cancel,
            description: description,
            destructive: destructive,
          ),
        ) ==
        true;
  }

  Future<bool> confirm(
    String title,
    String description,
    Future<void> Function() save, {
    String submit = 'Confirm',
    String cancel = 'Cancel',
    bool destructive = false,
  }) => form(
    title,
    [],
    (_) => save(),
    submit: submit,
    cancel: cancel,
    description: description,
    destructive: destructive,
  );
  Future<void> secret(
    String value, {
    String label = 'One-time credential',
  }) async {
    if (!mounted) return;
    await scopedDialog<void>(
      (context) => RaftAlertDialog(
        title: Text(raftText(context, label)),
        content: SizedBox(
          width: 480,
          child: RaftSecretView(
            value: value,
            label: 'Save this credential before closing.',
            onCopy: (value) => Clipboard.setData(ClipboardData(text: value)),
          ),
        ),
        actions: [
          RaftButton.text(
            onPressed: () => Navigator.pop(context),
            child: Text(raftText(context, 'Close')),
          ),
        ],
      ),
    );
  }

  Widget page(
    String title,
    List<Widget> children, {
    List<Widget> actions = const [],
  }) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final titleWidget = Text(
              raftText(context, title),
              style: Theme.of(context).textTheme.headlineSmall,
            );
            final refresh = RaftTooltip(
              message: raftText(context, 'Refresh'),
              child: RaftButton.iconAction(
                onPressed: busy ? null : reload,
                icon: const Icon(Icons.refresh),
              ),
            );
            if (constraints.maxWidth < 600) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: titleWidget),
                      refresh,
                    ],
                  ),
                  if (actions.isNotEmpty)
                    Wrap(spacing: 4, runSpacing: 4, children: actions),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: titleWidget),
                ...actions,
                refresh,
              ],
            );
          },
        ),
      ),
      if (error != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: RaftErrorBanner(error!, small: true),
        ),
      if (loading) const RaftProgressBar(),
      Expanded(
        child: ListView(
          key: PageStorageKey((widget.runtimeType, title)),
          padding: raftScrollPadding(context, const EdgeInsets.all(16)),
          children: children,
        ),
      ),
    ],
  );
  Widget heading(String title) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(
      raftText(context, title),
      style: Theme.of(context).textTheme.titleMedium,
    ),
  );

  Widget action(
    String label,
    VoidCallback? callback, {
    IconData? icon,
    RaftGlyph? glyph,
    double glyphSize = 14,
  }) => RaftButton.text(
    onPressed: busy ? null : callback,
    icon: glyph != null
        ? RaftIcon(glyph, size: glyphSize)
        : Icon(icon ?? Icons.chevron_right),
    label: Text(raftText(context, label)),
  );
  @override
  void dispose() {
    if (_loadingRequest == null) saveSnapshot();
    WidgetsBinding.instance.removeObserver(this);
    _listenedController?.removeListener(_workspaceChanged);
    _request++;
    super.dispose();
  }
}
