import '../data/workspace_controller.dart';

Future<void> activityMarkAllRead(
  WorkspaceController w,
  Future<void> Function() send,
) async {
  await w.conversationReads.readTogglesSettled();
  await send();
}
