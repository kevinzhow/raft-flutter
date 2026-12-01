const maxMessageAttachments = 10;

const freeSingleFileUploadLimitBytes = 50 * 1024 * 1024;
const proSingleFileUploadLimitBytes = 200 * 1024 * 1024;

const monthlyUploadUsedUpBelowBytes = 1024 * 1024;

class MonthlyUploadQuota {
  const MonthlyUploadQuota({
    required this.month,
    required this.limitBytes,
    required this.remainingBytes,
    this.appsumo = false,
  });

  final String month;
  final int limitBytes, remainingBytes;
  final bool appsumo;

  static MonthlyUploadQuota? read(Object? value) {
    if (value is! Map) return null;
    final month = value['month'], limit = value['limitBytes'];
    final remaining = value['remainingBytes'];
    if (month is! String || !RegExp(r'^\d{4}-\d{2}$').hasMatch(month)) {
      return null;
    }
    if (limit is! num || !limit.isFinite || limit <= 0) return null;
    if (remaining is! num || !remaining.isFinite || remaining < 0) return null;
    final grant = value['appsumo'];
    return MonthlyUploadQuota(
      month: month,
      limitBytes: limit.toInt(),
      remainingBytes: remaining.toInt(),
      appsumo:
          value['source'] == 'appsumo' ||
          (grant is Map && grant['tier'] is String),
    );
  }

  DateTime get resetsAt {
    final parts = month.split('-').map(int.parse).toList();
    return DateTime.utc(parts[0], parts[1] + 1, 1);
  }

  @override
  bool operator ==(Object other) =>
      other is MonthlyUploadQuota &&
      other.month == month &&
      other.limitBytes == limitBytes &&
      other.remainingBytes == remainingBytes &&
      other.appsumo == appsumo;

  @override
  int get hashCode => Object.hash(month, limitBytes, remainingBytes, appsumo);
}

class AttachmentUploadLimits {
  const AttachmentUploadLimits({required this.maxBytes, this.monthlyUpload});
  final int maxBytes;
  final MonthlyUploadQuota? monthlyUpload;

  static AttachmentUploadLimits? parse(Object? value) {
    final max = value is Map ? value['maxBytes'] : null;
    if (max is! num || !max.isFinite || max <= 0) return null;
    return AttachmentUploadLimits(
      maxBytes: max.toInt(),
      monthlyUpload: MonthlyUploadQuota.read((value as Map)['monthlyUpload']),
    );
  }
}

enum AttachmentRejectionReason { size, count, empty, quota, unchecked }

enum NotAttachedReason { size, count, empty, unchecked }

class RejectedAttachment<T> {
  const RejectedAttachment(this.file, this.reason);
  final T file;
  final AttachmentRejectionReason reason;
}

class AttachmentSelectionDecision<T> {
  const AttachmentSelectionDecision(this.accepted, this.rejected, this.limits);
  final List<T> accepted;

  final List<RejectedAttachment<T>> rejected;

  final AttachmentUploadLimits? limits;
}

AttachmentSelectionDecision<T> decideAttachmentSelection<T>({
  required int existingCount,
  required List<T> candidates,
  required int Function(T) sizeOf,
  required AttachmentUploadLimits? limits,
}) {
  if (limits == null) {
    return AttachmentSelectionDecision<T>(const [], [
      for (final file in candidates)
        RejectedAttachment(file, AttachmentRejectionReason.unchecked),
    ], null);
  }
  final accepted = <T>[], rejected = <RejectedAttachment<T>>[];
  var slots = (maxMessageAttachments - existingCount).clamp(
    0,
    maxMessageAttachments,
  );
  var quota = limits.monthlyUpload?.remainingBytes;
  for (final file in candidates) {
    final size = sizeOf(file);
    AttachmentRejectionReason? reason;
    if (size == 0) {
      reason = AttachmentRejectionReason.empty;
    } else if (size > limits.maxBytes) {
      reason = AttachmentRejectionReason.size;
    } else if (slots <= 0) {
      reason = AttachmentRejectionReason.count;
    } else if (quota != null && size > quota) {
      reason = AttachmentRejectionReason.quota;
    }
    if (reason != null) {
      rejected.add(RejectedAttachment(file, reason));
      continue;
    }
    accepted.add(file);
    slots--;
    if (quota != null) quota -= size;
  }
  return AttachmentSelectionDecision<T>(accepted, rejected, limits);
}

enum AttachmentUpgradeGate { fileSize, monthlyQuota }

typedef LimitFile = ({String name, int size});

class UploadLimitContext {
  const UploadLimitContext.fileSize(this.files) : quota = null;
  const UploadLimitContext.monthlyQuota(
    MonthlyUploadQuota this.quota,
    this.files,
  );
  final MonthlyUploadQuota? quota;
  final List<LimitFile> files;
  bool get isQuota => quota != null;
}

class AttachmentRejectionPlan<T> {
  const AttachmentRejectionPlan(
    this.upgradeGate,
    this.upgradeContext,
    this.keep,
  );
  final AttachmentUpgradeGate? upgradeGate;
  final UploadLimitContext? upgradeContext;

  final List<({T file, NotAttachedReason reason})> keep;
}

AttachmentRejectionPlan<T> planAttachmentRejection<T>({
  required List<RejectedAttachment<T>> rejected,
  required AttachmentUploadLimits? limits,
  required bool freePlan,
  required String Function(T) nameOf,
  required int Function(T) sizeOf,
}) {
  bool proTakes(RejectedAttachment<T> entry) =>
      freePlan &&
      (entry.reason == AttachmentRejectionReason.quota ||
          (entry.reason == AttachmentRejectionReason.size &&
              sizeOf(entry.file) <= proSingleFileUploadLimitBytes));
  final recoverable = [
    for (final entry in rejected)
      if (proTakes(entry) ||
          (entry.reason == AttachmentRejectionReason.quota &&
              (limits?.monthlyUpload?.appsumo ?? false)))
        entry,
  ];
  final overQuota = [
    for (final e in recoverable)
      if (e.reason == AttachmentRejectionReason.quota) e,
  ];
  final quota = limits?.monthlyUpload;
  List<LimitFile> named(Iterable<RejectedAttachment<T>> list) => [
    for (final e in list) (name: nameOf(e.file), size: sizeOf(e.file)),
  ];
  AttachmentUpgradeGate? gate;
  UploadLimitContext? context;
  if (overQuota.isNotEmpty && quota != null) {
    gate = AttachmentUpgradeGate.monthlyQuota;
    context = UploadLimitContext.monthlyQuota(quota, named(overQuota));
  } else if (recoverable.isNotEmpty) {
    gate = AttachmentUpgradeGate.fileSize;
    context = UploadLimitContext.fileSize(
      named([
        for (final e in recoverable)
          if (e.reason == AttachmentRejectionReason.size) e,
      ]),
    );
  }
  final keep = <({T file, NotAttachedReason reason})>[];
  for (final entry in rejected) {
    if (proTakes(entry) || entry.reason == AttachmentRejectionReason.quota) {
      continue;
    }
    keep.add((
      file: entry.file,
      reason: switch (entry.reason) {
        AttachmentRejectionReason.size => NotAttachedReason.size,
        AttachmentRejectionReason.count => NotAttachedReason.count,
        AttachmentRejectionReason.empty => NotAttachedReason.empty,
        _ => NotAttachedReason.unchecked,
      },
    ));
  }
  return AttachmentRejectionPlan<T>(gate, context, keep);
}

class NotAttached {
  const NotAttached(this.reason, this.maxBytes);
  final NotAttachedReason reason;

  final int? maxBytes;
}
