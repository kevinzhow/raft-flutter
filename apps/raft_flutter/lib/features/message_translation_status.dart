import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/message_translation_store.dart';

/// Web MessageItem `TranslationIndicator` for chat and public messages.
/// The owning surface supplies the store when an action is invoked.
Widget? buildMessageTranslationStatus(
  BuildContext context,
  RaftMessage message,
  MessageTranslationPresentation translation, {
  required MessageTranslationStore Function() store,
}) {
  final entry = translation.entry;
  if (entry == null || !entry.indicated) return null;
  final RaftMessageTranslationStatus status;
  if (entry.hasContent) {
    final original = translation.showingOriginal;
    status = RaftMessageTranslationStatus(
      tone: RaftMessageTranslationTone.normal,
      actionLabel: raftText(
        context,
        original ? 'Show Translation' : 'Show Original',
      ),
      tooltip: raftText(
        context,
        original
            ? 'Original shown. Show translation'
            : 'Translated. Show original',
      ),
      onAction: () => store().setShowOriginal(message.id, !original),
    );
  } else if (entry.status == MessageTranslationStatus.pending) {
    status = RaftMessageTranslationStatus(
      tone: RaftMessageTranslationTone.pending,
      message: raftText(context, 'Translating…'),
      tooltip: raftText(context, 'Translating'),
    );
  } else {
    final unavailable = raftText(context, 'Translation unavailable');
    status = RaftMessageTranslationStatus(
      tone: RaftMessageTranslationTone.failed,
      message: unavailable,
      actionLabel: raftText(context, 'Retry'),
      tooltip: unavailable,
      onAction: () => unawaited(store().translate(message)),
    );
  }
  return KeyedSubtree(
    key: ValueKey('message-translation-indicator-${message.id}'),
    child: status,
  );
}
