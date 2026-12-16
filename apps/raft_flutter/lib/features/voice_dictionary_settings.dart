import 'package:flutter/material.dart';

import '../data/workspace_controller.dart';
import '../data/voice_dictionary_store.dart';
import 'server_rollout_flags.dart';
import 'voice_dictionary_card.dart';

class VoiceDictionarySettingsSection extends StatefulWidget {
  const VoiceDictionarySettingsSection({super.key, required this.controller});
  final WorkspaceController controller;
  @override
  State<VoiceDictionarySettingsSection> createState() =>
      _VoiceDictionarySettingsSectionState();
}

class _VoiceDictionarySettingsSectionState
    extends State<VoiceDictionarySettingsSection> {
  late var flags = _DictionaryFlags(widget.controller);
  late var generation = widget.controller.client.generation;
  @override
  void didUpdateWidget(VoiceDictionarySettingsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        generation != widget.controller.client.generation) {
      flags.dispose();
      flags = _DictionaryFlags(widget.controller);
      generation = widget.controller.client.generation;
    }
  }

  @override
  void dispose() {
    flags.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: flags,
    builder: (context, _) => VoiceDictionaryCard(
      key: ValueKey((
        widget.controller.client.generation,
        widget.controller.client.serverId,
        widget.controller.client.user?.id,
      )),
      store: VoiceDictionaryStore.of(widget.controller.client),
      flagEnabled: flags.enabled,
    ),
  );
}

class _DictionaryFlags extends ServerRolloutFlags {
  bool _disposed = false;

  // The settings page and session both own teardown paths.
  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    super.dispose();
  }

  _DictionaryFlags(super.w) {
    watchWorkspace();
  }
  @override
  List<String> get rolloutKeys => const ['voice_dictation_dictionary_v0'];
  bool get enabled => rolloutValue(rolloutKeys.single) == true;
}

/// Web canUseComposerVoiceDictation, independent of audio capture APIs.
class VoiceDictationSettingsGate extends ServerRolloutFlags {
  bool _disposed = false;
  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    super.dispose();
  }

  VoiceDictationSettingsGate(super.w) {
    watchWorkspace();
  }
  @override
  List<String> get rolloutKeys => const ['voice_dictation_v1'];
  bool get allowed {
    final role = w.server?.string('role');
    return rolloutValue('voice_dictation_v1') == true &&
        role != null &&
        role != 'guest';
  }
}
