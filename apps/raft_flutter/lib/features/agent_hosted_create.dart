import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/agent_hosted_runtime.dart';
import '../data/workspace_controller.dart';
import 'agent_hosted_model_choice.dart';
import 'agent_hosted_provider.dart';

const hostedComputerChoice = '__hosted_runtime__';

const hostedCardHosting = 'antiproton';

class HostedCreateChoice extends ChangeNotifier {
  HostedCreateChoice(
    WorkspaceController controller, {
    required this.enabled,
    required this.noComputers,
    String? prefilledHosting,
    this.prefilledModel,
  }) : availability = HostedRuntimeAvailability(controller),
       models = HostedModelsLoader(controller),
       selected = prefilledHosting == hostedCardHosting {
    availability.addListener(_changed);
    models.addListener(_changed);
  }

  final bool enabled;

  bool noComputers;

  final String? prefilledModel;

  final HostedRuntimeAvailability availability;
  final HostedModelsLoader models;

  bool selected;
  String? _pick;
  bool _picked = false, _disposed = false;

  void start() {
    if (enabled) unawaited(availability.load());
  }

  bool get offered => enabled && availability.available;

  bool get active => offered && (selected || noComputers);

  bool get loading => active && models.status == HostedModelsStatus.loading;

  String? get model {
    final view = models.view;
    if (view == null || view.locked || !hostedModelPickerShown(view)) {
      return null;
    }
    if (_picked) return _pick;
    final card = prefilledModel;
    return card != null && view.models.any((m) => m.id == card) ? card : null;
  }

  String? get modelToSend => hostedModelToSend(models.view, model);

  void select(bool value) {
    if (selected == value) return;
    selected = value;
    _changed();
  }

  void pick(String? id) {
    _pick = id;
    _picked = true;
    _changed();
  }

  Map<String, Object?> get submission => {
    'external': true,
    'provider': hostedRuntimeProviderKind,
    'hostedModel': ?modelToSend,
  };

  RaftAgentSelectOption<String> option(BuildContext context) =>
      RaftAgentSelectOption(
        hostedComputerChoice,
        raftText(
          context,
          'Cloud agent, runs in the cloud · Free for a limited time',
        ),
      );

  List<Widget> fields(BuildContext context, {required bool busy}) {
    return [
      if (hostedModelPickerShown(models.view))
        RaftStableField(
          label: 'Model',
          child: HostedModelChoice(
            loader: models,
            value: model,
            onChanged: pick,
            enabled: !busy,
          ),
        ),
    ];
  }

  void _changed() {
    if (_disposed) return;
    models.ensure(active);
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    availability.removeListener(_changed);
    models.removeListener(_changed);
    availability.dispose();
    models.dispose();
    super.dispose();
  }
}
