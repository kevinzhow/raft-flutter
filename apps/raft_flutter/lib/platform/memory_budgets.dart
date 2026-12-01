import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:raft_ui/raft_ui.dart';

import 'device_memory.dart';

enum RaftMemoryClass { phone, desktop }

enum RaftMemoryTier { low, medium, high }

@immutable
class RaftMemoryBudgets {
  const RaftMemoryBudgets._({
    required this.memoryClass,
    required this.imageCacheEntries,
    required this.imageCacheBytes,
    required this.attachmentImageEntries,
    required this.attachmentImageDecodedBytes,
    required this.attachmentImageEncodedBytes,
    required this.attachmentImageActiveDecodedBytes,
    this.memoryTier = RaftMemoryTier.low,
  });

  final RaftMemoryClass memoryClass;
  final RaftMemoryTier memoryTier;

  final int imageCacheEntries, imageCacheBytes;

  final int attachmentImageEntries,
      attachmentImageDecodedBytes,
      attachmentImageEncodedBytes;

  final int attachmentImageActiveDecodedBytes;

  static const _mib = 1024 * 1024;

  static const phone = RaftMemoryBudgets._(
    memoryClass: RaftMemoryClass.phone,
    imageCacheEntries: 200,
    imageCacheBytes: 64 * _mib,
    attachmentImageEntries: 64,
    attachmentImageDecodedBytes: 64 * _mib,
    attachmentImageEncodedBytes: 32 * _mib,
    attachmentImageActiveDecodedBytes: 192 * _mib,
  );

  static const desktop = RaftMemoryBudgets._(
    memoryClass: RaftMemoryClass.desktop,
    imageCacheEntries: 500,
    imageCacheBytes: 128 * _mib,
    attachmentImageEntries: 64,
    attachmentImageDecodedBytes: 96 * _mib,
    attachmentImageEncodedBytes: 64 * _mib,
    attachmentImageActiveDecodedBytes: 384 * _mib,
  );

  static const avatarHotEntries = RaftHotImages.defaultMaxEntries;
  static const avatarHotBytes = RaftHotImages.defaultMaxBytes;
  static const avatarEncodedBytes = RaftImageBytes.defaultMemoryBudgetBytes;

  static const playerStillEntries = 24;
  static const playerStillBytes = 16 * _mib;

  static const playerRememberedEntries = 256;

  static const playerLive = 2;

  static RaftMemoryBudgets get current =>
      forPlatform(defaultTargetPlatform, memory: _deviceMemory);

  static DeviceMemoryInfo? _deviceMemory;

  static Future<void> initialize({
    Future<DeviceMemoryInfo?> Function()? probe,
  }) async {
    try {
      _deviceMemory = await (probe ?? readDeviceMemory)().timeout(
        const Duration(milliseconds: 500),
      );
    } catch (_) {
      _deviceMemory = null;
    }
  }

  @visibleForTesting
  static void resetDetection() => _deviceMemory = null;

  static RaftMemoryBudgets forPlatform(
    TargetPlatform platform, {
    DeviceMemoryInfo? memory,
  }) {
    final base = switch (platform) {
      TargetPlatform.android || TargetPlatform.iOS => phone,
      _ => desktop,
    };
    final bytes = memory?.totalBytes ?? 0;
    if (bytes <= 0 || memory!.lowRam) return base;
    final mobile = base.memoryClass == RaftMemoryClass.phone;
    final low = (mobile ? 3 : 8) * 1024 * _mib;
    final mid = (mobile ? 6 : 16) * 1024 * _mib;
    if (bytes <= low) return base;
    final high = bytes > mid;
    return RaftMemoryBudgets._(
      memoryClass: base.memoryClass,
      memoryTier: high ? RaftMemoryTier.high : RaftMemoryTier.medium,
      imageCacheEntries: base.imageCacheEntries,
      imageCacheBytes: base.imageCacheBytes,
      attachmentImageEntries: base.attachmentImageEntries,
      attachmentImageEncodedBytes: base.attachmentImageEncodedBytes,
      attachmentImageDecodedBytes:
          (mobile ? (high ? 256 : 128) : (high ? 256 : 192)) * _mib,
      attachmentImageActiveDecodedBytes:
          (mobile ? (high ? 768 : 384) : (high ? 1024 : 768)) * _mib,
    );
  }

  VoidCallback applyImageCache([ImageCache? cache]) {
    final target = cache ?? PaintingBinding.instance.imageCache;
    final entries = target.maximumSize, bytes = target.maximumSizeBytes;
    target
      ..maximumSize = imageCacheEntries
      ..maximumSizeBytes = imageCacheBytes;
    return () => target
      ..maximumSize = entries
      ..maximumSizeBytes = bytes;
  }

  List<String> describe() => [
    'imageCache $imageCacheEntries images / ${imageCacheBytes ~/ _mib} MiB',
    'attachmentImages $attachmentImageEntries images / '
        '${attachmentImageDecodedBytes ~/ _mib} MiB decoded / '
        '${attachmentImageEncodedBytes ~/ _mib} MiB encoded / '
        '${attachmentImageActiveDecodedBytes ~/ _mib} MiB active (${memoryTier.name})',
    'avatarHot $avatarHotEntries / ${avatarHotBytes ~/ _mib} MiB',
    'avatarBytes ${avatarEncodedBytes ~/ _mib} MiB',
    'playerStills $playerStillEntries / ${playerStillBytes ~/ _mib} MiB',
    'playerLive $playerLive',
    'playerRemembered $playerRememberedEntries',
  ];
}
