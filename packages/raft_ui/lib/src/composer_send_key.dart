import 'package:flutter/material.dart' show Theme;
import 'package:flutter/widgets.dart';

import 'interaction.dart';
import 'localization.dart';

enum RaftComposerSendKey { enter, modifiedEnter }

class RaftComposerSendKeyScope extends InheritedWidget {
  const RaftComposerSendKeyScope({
    super.key,
    required this.sendKey,
    this.hintShown = true,
    required super.child,
  });

  final RaftComposerSendKey sendKey;

  /// Web `ComposerSendKeyHintShownContext`: false where a line beside the box
  /// already names the key (the message edit box's "Esc to cancel · Ctrl+Enter
  /// to save"), so the composer shows no "{shortcut} to send" of its own.
  final bool hintShown;

  static RaftComposerSendKey of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<RaftComposerSendKeyScope>()
          ?.sendKey ??
      RaftComposerSendKey.enter;

  @override
  bool updateShouldNotify(RaftComposerSendKeyScope oldWidget) =>
      sendKey != oldWidget.sendKey || hintShown != oldWidget.hintShown;
}

/// The modified Enter as the platform names it.
String raftModifiedEnterLabel(BuildContext context) =>
    Theme.of(context).platform == TargetPlatform.macOS
    ? '⌘Enter'
    : 'Ctrl+Enter';

String? raftComposerSendKeyHint(
  BuildContext context, {
  required bool hasDraft,
}) {
  final scope = context
      .dependOnInheritedWidgetOfExactType<RaftComposerSendKeyScope>();
  if (!hasDraft ||
      !RaftInteraction.of(context).pointer ||
      scope?.sendKey != RaftComposerSendKey.modifiedEnter ||
      !scope!.hintShown) {
    return null;
  }
  return raftFormat(context, '{shortcut} to send', {
    'shortcut': raftModifiedEnterLabel(context),
  });
}
