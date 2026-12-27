import 'package:flutter/material.dart';

import '../data/workspace_controller.dart';
import '../data/voice_dictionary_store.dart';
import 'server_rollout_flags.dart';
import 'voice_dictionary_card.dart';

/// Settings > Voice dictation > Personal dictionary (Web v1.71.2: the
/// dictionary's feature flag is gone; the card always shows).
class VoiceDictionarySettingsSection extends StatelessWidget {
  const VoiceDictionarySettingsSection({super.key, required this.controller});
  final WorkspaceController controller;

  @override
  Widget build(BuildContext context) => VoiceDictionaryCard(
    key: ValueKey((
      controller.client.generation,
      controller.client.serverId,
      controller.client.user?.id,
    )),
    store: VoiceDictionaryStore.of(controller.client),
  );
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
