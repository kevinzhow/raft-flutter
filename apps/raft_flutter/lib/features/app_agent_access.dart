// Which of a Server's agents can use an installed App (Web 1.45
// features/apps: InstallAgentAccessChoice.tsx, #proj-apps:#102): the range an
// installation opens to, chosen when it is added.
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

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
