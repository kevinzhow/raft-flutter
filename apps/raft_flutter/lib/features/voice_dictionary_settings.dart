import 'package:flutter/material.dart';

import '../data/workspace_controller.dart';
import '../data/voice_dictionary_store.dart';
import 'server_rollout_flags.dart';
import 'voice_dictionary_card.dart';

class VoiceDictionarySettings extends StatefulWidget {
  const VoiceDictionarySettings({super.key, required this.controller});
  final WorkspaceController controller;
  @override
  State<VoiceDictionarySettings> createState() =>
      _VoiceDictionarySettingsState();
}

class _VoiceDictionarySettingsState extends State<VoiceDictionarySettings> {
  late final store = VoiceDictionaryStore.of(widget.controller.client);
  late final flags = _DictionaryFlags(widget.controller);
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
      store: store,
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
