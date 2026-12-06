// Which of a Server's agents can use an installed App (Web 1.45
// features/apps: InstallAgentAccessChoice.tsx, InstalledAppAgentAccess.tsx,
// AgentAccessChangeConfirm.tsx, #proj-apps:#102): the range an installation
// opens to, chosen when it is added and changed on its details after a
// preview of the agents the change names.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart' show RaftApiException;
import 'package:raft_ui/raft_ui.dart';

import '../data/cause_notice.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart' show WorkspaceEntityKind;
import 'management_support.dart' show managementMap, pageIdentity;
import 'second_factor_step_up.dart';
import 'sender_avatar_projection.dart';

/// An installation's range (`AppAgentAccessMode`): every agent of the Server,
/// new ones too, or only the agents turned on one by one.
enum AppAgentAccessMode {
  all,
  selected;

  /// The wire value's mode; anything else is [all] (Web
  /// connectedAppMapping.ts `agentAccessDefault`).
  static AppAgentAccessMode of(Object? raw) =>
      raw == 'selected' ? selected : all;

  /// The control's label, as the detail names the range.
  String get label => switch (this) {
    all => 'All agents',
    selected => 'Selected agents',
  };
}

/// "Who can use it" in an App's install confirmation (Web
/// InstallAgentAccessChoice): All agents or Selected agents, sent with the
/// install, so a radio group (a choice submitted with a form). Preselected as
/// the App suggests ([suggested]), and saying so when it suggests Selected
/// agents. Only the range: the agents are turned on in the App's details
/// after it is added. A null [onChanged] (the install is running) disables
/// it.
class InstallAgentAccessChoice extends StatelessWidget {
  const InstallAgentAccessChoice({
    super.key,
    required this.appName,
    required this.value,
    required this.suggested,
    required this.onChanged,
  });

  final String appName;
  final AppAgentAccessMode value, suggested;
  final ValueChanged<AppAgentAccessMode>? onChanged;

  @override
  Widget build(BuildContext context) => RaftField(
    key: const ValueKey('apps-install-agent-access'),
    label: raftText(context, 'Who can use it'),
    hint: suggested == AppAgentAccessMode.selected
        ? raftFormat(context, '{app} suggests Selected agents.', {
            'app': appName,
          })
        : null,
    child: RaftRadioGroup<AppAgentAccessMode>(
      value: value,
      onChanged: onChanged == null
          ? null
          : (next) {
              if (next != value) onChanged!(next);
            },
      spacing: RaftSpace.x1,
      children: [
        for (final (mode, description) in const [
          (AppAgentAccessMode.all, 'Every agent in this server, new ones too.'),
          (
            AppAgentAccessMode.selected,
            'None at first. Turn agents on in its details after you add it.',
          ),
        ])
          RaftRadioGroupItem<AppAgentAccessMode>(
            key: ValueKey('apps-install-agent-access-${mode.name}'),
            value: mode,
            crossAxisAlignment: CrossAxisAlignment.start,
            minHeight: 44,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: RaftSpace.half,
              children: [
                RaftListRowTitle(mode.label),
                RaftListRowDescription(description, wrap: true),
              ],
            ),
          ),
      ],
    ),
  );
}

/// An installation's agent access as the App's record carries it
/// (`agentAccess`, Web `AppAgentAccess`): the agents that can use it and
/// those that can't, and which of those a person turned off.
class AppAgentAccess {
  const AppAgentAccess._({
    required this.mode,
    required this.agentIds,
    required this.exceptAgentIds,
    required this.turnedOff,
  });

  /// Null from a server that sends no mode: the range is shown as All agents
  /// and can't be changed here.
  final AppAgentAccessMode? mode;
  final List<String> agentIds, exceptAgentIds;
  final Set<String> turnedOff;

  /// The record's `agentAccess`, or null when the server sent none.
  static AppAgentAccess? of(Object? raw) {
    if (raw is! Map) return null;
    List<String> ids(Object? list) => [
      if (list is List)
        for (final id in list)
          if (id is String) id,
    ];
    return AppAgentAccess._(
      mode: raw['mode'] is String ? AppAgentAccessMode.of(raw['mode']) : null,
      agentIds: ids(raw['agentIds']),
      exceptAgentIds: ids(raw['exceptAgentIds']),
      turnedOff: {
        if (raw['turnedOff'] case final List entries)
          for (final entry in entries)
            if (entry is Map && entry['agentId'] is String)
              entry['agentId'] as String,
      },
    );
  }
}

/// A change the confirmation names (Web `PendingChange`): towards [mode],
/// the agents it changes ([changing]: turned off towards Selected agents,
/// turned on towards All agents) and the ones it leaves as they are
/// ([staying]). [vouch]: the server vouch on rather than the range.
class AgentAccessChange {
  const AgentAccessChange({
    required this.mode,
    required this.changing,
    required this.staying,
    this.vouch = false,
  });

  /// The server vouch on does what All agents does, read from the access
  /// the record carries: the agents off turn on, except the ones a person
  /// turned off, which stay off.
  factory AgentAccessChange.vouchOn(AppAgentAccess access) => AgentAccessChange(
    mode: AppAgentAccessMode.all,
    changing: [
      for (final id in access.exceptAgentIds)
        if (!access.turnedOff.contains(id)) id,
    ],
    staying: [
      for (final id in access.exceptAgentIds)
        if (access.turnedOff.contains(id)) id,
    ],
    vouch: true,
  );

  /// A preview (`GET /integrations/installs/:id/agent-access?mode=`, or the
  /// one a 409 carries) of the change to [mode].
  factory AgentAccessChange.preview(AppAgentAccessMode mode, Map preview) {
    List<String> ids(String key) => [
      if (preview[key] case final List list)
        for (final id in list)
          if (id is String) id,
    ];
    final off = mode == AppAgentAccessMode.selected;
    return AgentAccessChange(
      mode: mode,
      changing: ids(off ? 'turningOff' : 'turningOn'),
      staying: ids(off ? 'stayingOn' : 'stayingOff'),
    );
  }

  final AppAgentAccessMode mode;
  final List<String> changing, staying;
  final bool vouch;

  bool get turnsOff => mode == AppAgentAccessMode.selected;

  /// What the server checks the change against: the lists the person saw.
  Map<String, List<String>> get expected => turnsOff
      ? {'turningOff': changing, 'stayingOn': staying}
      : {'turningOn': changing, 'stayingOff': staying};
}

/// "Who can use it" on an installed App's detail (Web
/// InstalledAppAgentAccess): which of this Server's agents can use the App,
/// each signing in as itself. "Available to" is the range, All agents or
/// Selected agents; an owner or admin changes it, and each change shows the
/// agents it names first ([AgentAccessChange]) and is sent with them, so a
/// change that moved meanwhile asks again. Anyone else reads the range. An
/// App built here has the server vouch in its place: an owner or admin turns
/// it on after the same confirmation (as All agents) and off at once.
/// [record] is the App's record (`agentAccess`, `installationId`,
/// `appType`, `serverVouched`); nothing shows when the server sent no access.
/// [onChanged] reads the records again.
class InstalledAppAgentAccess extends StatefulWidget {
  const InstalledAppAgentAccess({
    super.key,
    required this.workspace,
    required this.appId,
    required this.appName,
    required this.record,
    required this.serverName,
    required this.onChanged,
  });

  final WorkspaceController workspace;
  final String appId, appName, serverName;
  final Map<String, dynamic> record;
  final Future<void> Function() onChanged;

  @override
  State<InstalledAppAgentAccess> createState() =>
      _InstalledAppAgentAccessState();
}

class _InstalledAppAgentAccessState extends State<InstalledAppAgentAccess> {
  late final notice = CauseNotice(scope: () => pageIdentity(w));
  bool busy = false;

  @override
  void initState() {
    super.initState();
    // A change names agents by id: read them, so its confirmation can name
    // each one.
    unawaited(w.services.entityDirectory.refresh(WorkspaceEntityKind.agents));
  }

  WorkspaceController get w => widget.workspace;
  String? get installationId => widget.record['installationId'] as String?;
  String get vouchPath => '/integrations/clients/${widget.appId}/server-vouch';

  /// On asks first, as All agents does; off is sent at once (Web
  /// handleVouchChange).
  Future<void> setVouch(bool vouched, AppAgentAccess access) async {
    if (busy) return;
    final identity = pageIdentity(w);
    if (vouched) {
      setState(notice.clear);
      await showAgentAccessChange(
        context,
        w,
        appName: widget.appName,
        change: AgentAccessChange.vouchOn(access),
        send: (_) => sendVouch(identity),
      );
      return;
    }
    setState(() {
      notice.clear();
      busy = true;
    });
    Object? refusal;
    try {
      await w.client.request('PUT', vouchPath, data: {'vouched': false});
    } catch (e) {
      refusal = e;
    }
    if (!mounted || identity != pageIdentity(w)) return;
    if (refusal == null) await widget.onChanged();
    if (!mounted || identity != pageIdentity(w)) return;
    setState(() {
      busy = false;
      if (refusal != null) {
        notice.raise(
          userErrorText(
            refusal,
            fallback: 'Failed to update app',
            where: 'app agent access',
          ),
        );
      }
    });
  }

  /// The vouch on, confirmed: letting every agent use it asks the second
  /// step (Web reason agentAccess).
  Future<AgentAccessChange?> sendVouch(String identity) async {
    if (!mounted || identity != pageIdentity(w)) return null;
    try {
      await withSecondFactorStepUp(
        context,
        w.client,
        () => w.client.request('PUT', vouchPath, data: {'vouched': true}),
        reason: StepUpReason.agentAccess,
      );
    } on SecondFactorStepUpCancelled {
      return null;
    } catch (e) {
      throw RaftUserError(
        userErrorText(
          e,
          fallback: 'Failed to update app',
          where: 'app agent access',
        ),
      );
    }
    if (mounted && identity == pageIdentity(w)) await widget.onChanged();
    return null;
  }

  /// Preview first, then confirm what it names.
  Future<void> requestRange(AppAgentAccessMode next) async {
    final id = installationId;
    if (id == null || busy) return;
    final identity = pageIdentity(w);
    setState(() {
      notice.clear();
      busy = true;
    });
    AgentAccessChange? change;
    try {
      final data = await w.client.get(
        '/integrations/installs/$id/agent-access',
        query: {'mode': next.name},
      );
      change = AgentAccessChange.preview(next, managementMap(data));
    } catch (_) {
      change = null;
    }
    if (!mounted || identity != pageIdentity(w)) return;
    setState(() {
      busy = false;
      if (change == null) {
        notice.raise('Couldn’t read which agents this changes. Try again.');
      }
    });
    if (change == null) return;
    await showAgentAccessChange(
      context,
      w,
      appName: widget.appName,
      change: change,
      send: (change) => sendRange(id, change, identity),
    );
  }

  /// The change as the person confirmed it; a fresh preview when the agents
  /// it names moved since (409), to confirm again.
  Future<AgentAccessChange?> sendRange(
    String id,
    AgentAccessChange change,
    String identity,
  ) async {
    if (!mounted || identity != pageIdentity(w)) return null;
    try {
      // Opening the App to every agent asks the second step, as adding it
      // does (Web reason agentAccess).
      await withSecondFactorStepUp(
        context,
        w.client,
        () => w.client.request(
          'PUT',
          '/integrations/installs/$id/agent-access',
          data: {'mode': change.mode.name, 'expected': change.expected},
        ),
        reason: StepUpReason.agentAccess,
      );
    } on SecondFactorStepUpCancelled {
      return null;
    } catch (e) {
      final fresh = e is RaftApiException && e.status == 409
          ? e.details['preview']
          : null;
      if (fresh is Map) return AgentAccessChange.preview(change.mode, fresh);
      throw RaftUserError(
        userErrorText(
          e,
          fallback: 'Failed to update app',
          where: 'app agent access',
        ),
      );
    }
    if (mounted && identity == pageIdentity(w)) await widget.onChanged();
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final access = AppAgentAccess.of(widget.record['agentAccess']);
    if (access == null) return const SizedBox.shrink();
    final mode = access.mode ?? AppAgentAccessMode.all;
    final editable =
        w.can('manageIntegrations') &&
        installationId != null &&
        access.mode != null;
    final error = notice.message;
    return RaftConnectedAppDetailSection(
      key: const ValueKey('connected-app-usage'),
      title: 'Who can use it',
      description: raftText(
        context,
        'Each signs in as itself, never with anyone’s account.',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RaftSpace.x3,
        children: [
          if (error != null) RaftErrorBanner(raftText(context, error)),
          if (widget.record['appType'] == 'server_local')
            _VouchRow(
              vouched: widget.record['serverVouched'] == true,
              editable: w.can('manageExternalAuth'),
              busy: busy,
              onChanged: (vouched) => setVouch(vouched, access),
            )
          else
            _ScopeRow(
              mode: mode,
              editable: editable,
              busy: busy,
              onRequestChange: (next) => requestRange(next),
            ),
          if (access.agentIds.isEmpty && access.exceptAgentIds.isEmpty)
            RaftListRowDescription(
              key: const ValueKey('agent-access-no-agents'),
              raftFormat(context, 'No agents in {server} yet.', {
                'server': widget.serverName,
              }),
              wrap: true,
            ),
        ],
      ),
    );
  }
}

/// "Available to" (Web AgentAccessScopeRow): the title and a segmented
/// control that only asks (the caller confirms first, so the control keeps
/// the installation's range until it changed), under the title where the row
/// is narrow. Not [editable]: the range, and that an owner or admin chooses
/// it.
class _ScopeRow extends StatelessWidget {
  const _ScopeRow({
    required this.mode,
    required this.editable,
    required this.busy,
    required this.onRequestChange,
  });

  final AppAgentAccessMode mode;
  final bool editable, busy;
  final ValueChanged<AppAgentAccessMode> onRequestChange;

  @override
  Widget build(BuildContext context) {
    const title = RaftListRowTitle('Available to');
    if (!editable) {
      return Column(
        key: const ValueKey('agent-access-scope'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RaftSpace.half,
        children: [
          title,
          RaftListRowDescription(
            mode == AppAgentAccessMode.all
                ? 'All agents. An owner or admin chooses.'
                : 'Selected agents. An owner or admin chooses.',
            wrap: true,
          ),
        ],
      );
    }
    return LayoutBuilder(
      key: const ValueKey('agent-access-scope'),
      builder: (context, constraints) {
        // Web `@max-lg`: under 32rem of its own width the control goes under
        // the title and takes the row.
        final narrow = constraints.maxWidth < 512;
        final control = RaftSegmentedControl<AppAgentAccessMode>(
          value: mode,
          label: raftText(context, 'Available to'),
          disabled: busy,
          expand: narrow,
          items: [
            for (final option in AppAgentAccessMode.values)
              RaftSegmentedOption(
                value: option,
                label: raftText(context, option.label),
                itemKey: ValueKey('agent-access-scope-${option.name}'),
              ),
          ],
          onChanged: (next) {
            if (next != mode) onRequestChange(next);
          },
        );
        return narrow
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: RaftSpace.x2,
                children: [title, control],
              )
            : Row(
                spacing: RaftSpace.x3,
                children: [
                  Expanded(child: title),
                  control,
                ],
              );
      },
    );
  }
}

/// The server vouch (Web AgentAccessVouchRow), in place of the range on an
/// App built here: on, every agent here can use it with no one's approval
/// (as All agents); off, each needs a person's approval. Owners and admins
/// switch it ([editable]); anyone else reads it, and that an owner or admin
/// chooses it. The title is a sentence, so it wraps.
class _VouchRow extends StatelessWidget {
  const _VouchRow({
    required this.vouched,
    required this.editable,
    required this.busy,
    required this.onChanged,
  });

  final bool vouched, editable, busy;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final title = raftText(context, 'All agents on this server can use it');
    return Row(
      key: const ValueKey('connected-app-server-vouch'),
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: RaftSpace.x3,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.half,
            children: [
              Text(
                title,
                style: t.scale(
                  RaftTypeScale.subhead,
                  weight: FontWeight.w600,
                  color: t.ui.foreground,
                ),
              ),
              RaftListRowDescription(
                editable ? 'No approval needed for each agent.' : 'No approval needed for each agent. An owner or admin chooses.',
                wrap: true,
              ),
            ],
          ),
        ),
        RaftSwitch(
          key: const ValueKey('connected-app-server-vouch-switch'),
          value: vouched,
          enabled: editable && !busy,
          semanticLabel: title,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// Confirms [change] (Web AgentAccessChangeConfirm), in both directions,
/// with every agent it names and how many: towards Selected agents the ones
/// that turn off and the ones that stay on (a warning: switching back undoes
/// it); towards All agents the ones that turn on and the ones a person
/// turned off, which stay off. Focus starts on Cancel; an empty list is left
/// out. [send] makes the change: a fresh change back (the agents moved since)
/// shows its lists and says so, to confirm again.
Future<void> showAgentAccessChange(
  BuildContext context,
  WorkspaceController workspace, {
  required String appName,
  required AgentAccessChange change,
  required Future<AgentAccessChange?> Function(AgentAccessChange) send,
}) => showRaftDialog<bool>(
  context: context,
  barrierDismissible: false,
  // Over the App's detail, whose backdrop is already drawn.
  nestedBackdrop: false,
  builder: (_) => _AgentAccessChangeDialog(
    workspace: workspace,
    appName: appName,
    change: change,
    send: send,
  ),
);

class _AgentAccessChangeDialog extends StatefulWidget {
  const _AgentAccessChangeDialog({
    required this.workspace,
    required this.appName,
    required this.change,
    required this.send,
  });

  final WorkspaceController workspace;
  final String appName;
  final AgentAccessChange change;
  final Future<AgentAccessChange?> Function(AgentAccessChange) send;

  @override
  State<_AgentAccessChangeDialog> createState() =>
      _AgentAccessChangeDialogState();
}

class _AgentAccessChangeDialogState extends State<_AgentAccessChangeDialog> {
  late AgentAccessChange change = widget.change;

  Future<void> confirm() async {
    final fresh = await widget.send(change);
    if (fresh == null) return;
    if (mounted) setState(() => change = fresh);
    throw const RaftUserError(
      'The agents this changes are different now. Check the lists again.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final off = change.turnsOff;
    final count = change.changing.length;
    String format(String one, String other) => raftFormat(
      context,
      count == 1 ? one : other,
      {'count': count, 'app': widget.appName},
    );
    final title = count == 0
        ? raftFormat(
            context,
            off
                ? 'Switch {app} to selected agents?'
                : 'Switch {app} to all agents?',
            {'app': widget.appName},
          )
        : off
        ? format(
            'Turn off {app} for 1 agent?',
            'Turn off {app} for {count} agents?',
          )
        : format(
            'Turn on {app} for 1 agent?',
            'Turn on {app} for {count} agents?',
          );
    return RaftConfirmDialog(
      title: title,
      plainMessage: true,
      initialFocusCancel: true,
      confirmKey: const ValueKey('agent-access-change-confirm-button'),
      confirmVariant: off
          ? RaftButtonRecipeVariant.warning
          : RaftButtonRecipeVariant.primary,
      confirmLabel: count == 0
          ? raftText(context, 'Switch')
          : off
          ? format('Turn off for 1 agent', 'Turn off for {count} agents')
          : format('Turn on for 1 agent', 'Turn on for {count} agents'),
      cancelLabel: raftText(context, 'Cancel'),
      loadingLabel: raftText(context, 'Changing…'),
      onConfirm: confirm,
      content: Column(
        key: const ValueKey('agent-access-change-confirm'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: RaftSpace.x4,
        children: [
          Text(
            raftText(
              context,
              change.vouch
                  // The vouch also says what it means beyond the agents.
                  ? 'New agents will be able to use it too. It keeps working if whoever made it leaves or stops being an admin. Turning it off later only stops new access.'
                  : off
                  ? 'Only selected agents will be able to use it. New agents start off.'
                  : 'New agents will be able to use it too.',
            ),
          ),
          if (count > 0)
            _AgentList(
              key: const ValueKey('agent-access-change-changing'),
              workspace: widget.workspace,
              title: raftFormat(
                context,
                off ? 'Turns off · {count}' : 'Turns on · {count}',
                {'count': count},
              ),
              hint: off
                  ? 'They haven’t used it yet. Switching back to All agents turns them on again.'
                  : 'They can use it right away.',
              agents: change.changing,
            ),
          if (change.staying.isNotEmpty)
            _AgentList(
              key: const ValueKey('agent-access-change-staying'),
              workspace: widget.workspace,
              title: raftFormat(
                context,
                off ? 'Stays on · {count}' : 'Stays off · {count}',
                {'count': change.staying.length},
              ),
              hint: off ? 'They already have access, so they keep it.' : 'Someone turned them off. Turn them on one by one in the list.',
              agents: change.staying,
            ),
        ],
      ),
    );
  }
}

/// One list the confirmation names: its title and what it means, then the
/// agents in a list-row group ([hint] is English source text). The dialog's
/// body scrolls, so a long list
/// stays reachable at any text size (Web caps each list at `max-h-44`). An
/// agent this app can't name (still loading, or not visible here) has a row
/// all the same, so the list always has as many rows as its count says.
class _AgentList extends StatelessWidget {
  const _AgentList({
    super.key,
    required this.workspace,
    required this.title,
    required this.hint,
    required this.agents,
  });

  final WorkspaceController workspace;
  final String title, hint;
  final List<String> agents;

  @override
  Widget build(BuildContext context) {
    final directory = workspace.services.entityDirectory;
    final unknown = raftText(context, 'Unknown agent');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: RaftSpace.x2,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: RaftSpace.half,
          children: [
            RaftListRowTitle(title, localize: false),
            RaftListRowDescription(hint, wrap: true),
          ],
        ),
        // Names fill in as the agents' read lands.
        ListenableBuilder(
          listenable: directory,
          builder: (context, _) => RaftListRowGroup(
            children: [
              for (final id in agents)
                RaftListRow(
                  variant: RaftListRowVariant.plain,
                  interactive: false,
                  children: [
                    ...switch (directory.agent(id)) {
                      final agent? => [
                        ExcludeSemantics(
                          child: _avatar(id, agent, _name(agent)),
                        ),
                        RaftListRowBody(
                          children: [
                            RaftListRowTitle(_name(agent), localize: false),
                          ],
                        ),
                      ],
                      null => [
                        ExcludeSemantics(child: _avatar(id, null, unknown)),
                        RaftListRowBody(
                          children: [
                            RaftListRowTitle(unknown, localize: false),
                          ],
                        ),
                      ],
                    },
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  static String _name(Map<String, dynamic> agent) {
    final display = (agent['displayName'] as String?)?.trim() ?? '';
    return display.isNotEmpty ? display : '${agent['name'] ?? ''}';
  }

  /// [agent]: null for one this app can't name.
  Widget _avatar(String id, Map<String, dynamic>? agent, String name) {
    final avatar = projectSenderAvatar(
      origin: workspace.client.origin,
      senderId: id,
      senderType: 'agent',
      agents: [?agent],
      members: const [],
    );
    return RaftAvatar(
      name: name,
      size: 24,
      kind: RaftAvatarKind.agent,
      content: RaftAvatarContent(
        name: name,
        kind: RaftAvatarContentKind.agent,
        uploadedUrl: avatar.uploadedUrl,
        pixelKey: avatar.pixelKey,
      ),
    );
  }
}
