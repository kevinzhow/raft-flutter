import 'workspace_uploads.dart';

bool reorderUploadDrafts(List<UploadDraft> drafts, List<int> keys) {
  final byKey = {for (final draft in drafts) draft.key: draft};
  final moved = [for (final key in keys) ?byKey[key]];
  if (moved.length != keys.length || moved.toSet().length != moved.length) {
    return false;
  }
  final slots = [
    for (var i = 0; i < drafts.length; i++)
      if (moved.contains(drafts[i])) i,
  ];
  for (var i = 0; i < slots.length; i++) {
    drafts[slots[i]] = moved[i];
  }
  return true;
}
