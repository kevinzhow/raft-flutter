import 'attachment_limit_decision.dart';
import 'workspace_uploads.dart';

typedef SelectionLimits = ({
  AttachmentUploadLimits? limits,
  bool freePlan,
  String? serverId,
});

Future<SelectionLimits> readSelectionLimits(
  Future<dynamic> Function(String path) query,
  Map<String, dynamic>? server,
) async {
  AttachmentUploadLimits? limits;
  try {
    limits = AttachmentUploadLimits.parse(
      await query('/attachments/upload-capabilities'),
    );
  } catch (_) {}
  return (
    limits: limits,
    freePlan: (server?['plan'] ?? 'free') == 'free',
    serverId: server?['id'] as String?,
  );
}

final notAttachedOf = Expando<NotAttached>('notAttached');

({List<UploadDraft> accepted, AttachmentRejectionPlan<UploadDraft> plan})
applySelectionLimits(
  List<UploadDraft> list,
  List<UploadDraft> alive,
  SelectionLimits env,
) {
  final decision = decideAttachmentSelection<UploadDraft>(
    existingCount: list
        .where(
          (d) => !d.checking && notAttachedOf[d] == null && !alive.contains(d),
        )
        .length,
    candidates: alive,
    sizeOf: (d) => d.sizeBytes,
    limits: env.limits,
  );
  final plan = planAttachmentRejection<UploadDraft>(
    rejected: decision.rejected,
    limits: env.limits,
    freePlan: env.freePlan,
    nameOf: (d) => d.filename,
    sizeOf: (d) => d.sizeBytes,
  );
  final kept = {for (final k in plan.keep) k.file: k.reason};
  for (final draft in alive) {
    draft.checking = false;
    final reason = kept[draft];
    if (reason != null) {
      draft.canRetry = false;
      notAttachedOf[draft] = NotAttached(reason, env.limits?.maxBytes);
      draft.error = 'Not attached';
    } else if (!decision.accepted.contains(draft)) {
      list.remove(draft);
    }
  }
  return (accepted: decision.accepted, plan: plan);
}
