import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/agent_hosted_runtime.dart';
import 'agent_hosted_provider.dart';

const hostedChoiceDefaultId = '__hosted_default__';

String hostedDefaultChoiceLabel(BuildContext context, HostedModelsList? view) {
  final label = view?.defaultLabel;
  return label != null && label.isNotEmpty
      ? raftFormat(context, 'Default ({label})', {'label': label})
      : raftText(context, 'Provider default');
}

class HostedModelChoice extends StatelessWidget {
  const HostedModelChoice({
    super.key,
    required this.loader,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final HostedModelsLoader loader;

  final String? value;
  final ValueChanged<String?> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: loader,
    builder: (context, _) {
      final t = RaftTokens.of(context);
      final view = loader.view;
      switch (loader.status) {
        case HostedModelsStatus.loading:
          return Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              label: raftText(context, 'Loading...'),
              child: const RaftSpinner(),
            ),
          );
        case HostedModelsStatus.error:
          return RaftAgentInlineText(
            raftText(
              context,
              "Couldn't load the models, so the agent starts on the provider's default. You can change its model later in its profile.",
            ),
            action: raftText(context, 'Try again'),
            onAction: loader.reload,
            style: RaftPanelText.warningCaption(t),
            key: const ValueKey('hosted-model-choice-error'),
          );
        case HostedModelsStatus.ready:
          break;
      }
      if (view == null) return const SizedBox.shrink();
      if (view.locked) {
        return RaftGapColumn(
          key: const ValueKey('hosted-model-choice-locked'),
          gap: 4,
          children: [
            RaftCssText(
              view.defaultLabel ?? view.defaultModel ?? '',
              style: RaftPanelText.mono(t),
            ),
            RaftCssText(
              raftText(
                context,
                "An administrator has set this agent's model, so it can't be changed here.",
              ),
              style: RaftPanelText.caption(t),
            ),
          ],
        );
      }
      return RaftAgentCombobox(
        key: const ValueKey('hosted-model-choice'),
        label: 'Model',
        semanticLabel: raftText(context, 'Model'),
        placeholder: raftText(context, 'Model'),
        value: value ?? hostedChoiceDefaultId,
        enabled: enabled,
        items: [
          RaftComboboxItem(
            hostedChoiceDefaultId,
            hostedDefaultChoiceLabel(context, view),
          ),
          for (final m in view.models)
            RaftComboboxItem(
              m.id,
              m.label,
              hint: m.label == m.id ? null : m.id,
              keywords: m.id,
            ),
        ],
        onSelected: (id) => onChanged(id == hostedChoiceDefaultId ? null : id),
      );
    },
  );
}
