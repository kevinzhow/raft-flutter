import 'package:raft_client/raft_client.dart';

import '../data/workspace_controller.dart';
import 'management_support.dart'
    show cachedServerFlag, pageIdentity, rememberServerFlag;

const _gateFlag = 'attachment_preview_enabled';

bool? knownAttachmentPreviewGate(WorkspaceController w) =>
    cachedServerFlag(w, _gateFlag);

enum AttachmentPreviewGate { enabled, disabled, unauthorized }

Future<AttachmentPreviewGate> readAttachmentPreviewGate(
  WorkspaceController w,
) async {
  final identity = pageIdentity(w);
  try {
    final enabled = await w.attachmentMedia.previewEnabled();
    rememberServerFlag(w, _gateFlag, enabled, identity);
    return enabled
        ? AttachmentPreviewGate.enabled
        : AttachmentPreviewGate.disabled;
  } on RaftApiException catch (error) {
    return [401, 403].contains(error.status)
        ? AttachmentPreviewGate.unauthorized
        : AttachmentPreviewGate.enabled;
  } catch (_) {
    return AttachmentPreviewGate.enabled;
  }
}
