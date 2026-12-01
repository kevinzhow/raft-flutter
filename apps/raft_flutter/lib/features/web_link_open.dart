import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/device_preferences.dart';
import '../data/workspace_controller.dart';
import 'artifacts/artifact_message_links.dart' show mayLinkArtifacts;
import 'channel_side_flags.dart';
import 'channel_side_web_preview.dart';

enum WebLinkOpenPreference { beside, browser }

class WebLinkOpenPreferences implements Listenable {
  WebLinkOpenPreferences._();
  static final instance = WebLinkOpenPreferences._();

  static const key = 'raft.webLinkOpen.preference';

  final _listeners = <VoidCallback>{};

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);

  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  WebLinkOpenPreference? get value {
    final raw = DevicePreferences.current?.getString(key);
    return WebLinkOpenPreference.values
        .where((preference) => preference.name == raw)
        .firstOrNull;
  }

  void write(WebLinkOpenPreference? preference) {
    final preferences = DevicePreferences.current;
    if (preferences != null) {
      if (preference == null) {
        unawaited(preferences.remove(key));
      } else {
        unawaited(preferences.setString(key, preference.name));
      }
    }
    for (final listener in _listeners.toList()) {
      listener();
    }
  }
}

bool webPreviewAvailable(WorkspaceController w) =>
    ChannelSideFlags.of(w).webPreview && WebPreviewStore.of(w).platform.frames;

Future<bool> openWebLinkByPreference(
  BuildContext context,
  WorkspaceController w,
  String href, {
  required String conversationId,
  required void Function(String href) openExternal,
}) async {
  if (!webPreviewAvailable(w)) return false;
  if (webPreviewTarget(href, raftAppHostnames(w)) == null) return false;
  if (webPreviewConversationHost(w, conversationId) == null) return false;
  final preference = WebLinkOpenPreferences.instance.value;
  if (preference == WebLinkOpenPreference.browser) return false;
  void beside() {
    if (!openWebPreviewBeside(w, href, conversationId: conversationId)) {
      openExternal(href);
    }
  }

  if (preference == WebLinkOpenPreference.beside) {
    beside();
    return true;
  }
  final choice = await showWebLinkChoiceDialog(context);
  switch (choice) {
    case WebLinkOpenPreference.beside:
      WebLinkOpenPreferences.instance.write(choice);
      beside();
    case WebLinkOpenPreference.browser:
      WebLinkOpenPreferences.instance.write(choice);
      openExternal(href);
    case null:
      openExternal(href);
  }
  return true;
}

Listenable webPreviewAvailability(WorkspaceController w) => Listenable.merge([
  ChannelSideFlags.of(w),
  WebPreviewStore.of(w).platform.voiceOverState,
]);

bool openCardButtonBeside(
  WorkspaceController w,
  RaftCardButton button, {
  required String conversationId,
}) =>
    button.beside &&
    !mayLinkArtifacts(button.url) &&
    openWebPreviewBeside(w, button.url, conversationId: conversationId);

Future<WebLinkOpenPreference?> showWebLinkChoiceDialog(BuildContext context) =>
    showRaftDialog<WebLinkOpenPreference>(
      context: context,
      builder: (context) => const WebLinkChoiceDialog(),
    );

class WebLinkChoiceDialog extends StatelessWidget {
  const WebLinkChoiceDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    void choose(WebLinkOpenPreference? choice) =>
        Navigator.of(context).pop(choice);
    return RaftDialog.shell(
      surfaceKey: const ValueKey('web-link-choice-dialog'),
      title: raftText(context, 'Open links in Raft?'),
      maxWidth: 384,
      onClose: () => choose(null),
      body: Text(
        raftText(
          context,
          'Raft can show web pages beside the conversation, or hand them to your browser. You can change this in Settings › Appearance.',
        ),
        style: t.scale(RaftTypeScale.callout, color: t.ui.foregroundMuted),
      ),
      footer: [
        RaftButton(
          key: const ValueKey('web-link-choice-browser'),
          label: raftText(context, 'Use my browser'),
          uiVariant: RaftButtonVariant.ghost,
          uiSize: RaftButtonSize.lg,
          onPressed: () => choose(WebLinkOpenPreference.browser),
        ),
        RaftButton(
          key: const ValueKey('web-link-choice-beside'),
          label: raftText(context, 'Open beside'),
          uiVariant: RaftButtonVariant.primary,
          uiSize: RaftButtonSize.lg,
          onPressed: () => choose(WebLinkOpenPreference.beside),
        ),
      ],
    );
  }
}

class HowWebLinksOpenSetting extends StatelessWidget {
  const HowWebLinksOpenSetting({super.key, required this.controller});
  final WorkspaceController controller;

  @override
  Widget build(BuildContext context) {
    final flags = ChannelSideFlags.of(controller);
    final store = WebPreviewStore.of(controller);
    return ListenableBuilder(
      listenable: Listenable.merge([
        flags,
        WebLinkOpenPreferences.instance,
        store.platform.voiceOverState,
      ]),
      builder: (context, _) {
        if (!flags.webPreview || !store.platform.hasWebView) {
          return const SizedBox.shrink();
        }
        final t = RaftTokens.of(context);
        final recipe = RaftSettingsRowSpec(
          key: const ValueKey('how-web-links-open-setting'),
          title: raftText(context, 'How web links open'),
          description: raftText(
            context,
            'Where a web link in a message opens when you click it.',
          ),
          control: RaftSettingsSelect<WebLinkOpenPreference>(
            key: const ValueKey('how-web-links-open-select'),
            label: 'How web links open',
            placeholder: 'Ask on the first click',
            value: WebLinkOpenPreferences.instance.value,
            items: [
              RaftSelectItem(
                value: WebLinkOpenPreference.beside,
                label: raftText(context, 'In Raft, beside the conversation'),
              ),
              RaftSelectItem(
                value: WebLinkOpenPreference.browser,
                label: raftText(context, 'In your browser'),
              ),
            ],
            onChanged: (value) {
              if (value != null) WebLinkOpenPreferences.instance.write(value);
            },
          ),
        );
        return Padding(
          padding: const EdgeInsets.only(top: RaftSpace.x4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x2,
            children: [
              RaftSettingsRowGroup(rows: [recipe]),
              Text(
                raftText(context, 'Saved on this device.'),
                style: t.scale(
                  t.typeSlot('caption'),
                  color: t.colors['foreground-hint'],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
