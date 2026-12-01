import 'dart:ui' show Size;

enum MediaKind { image, video }

class MediaItem {
  const MediaItem({required this.kind, required this.metadata, this.duration});

  const MediaItem.image(Map<String, dynamic> metadata)
    : this(kind: MediaKind.image, metadata: metadata);

  const MediaItem.video(Map<String, dynamic> metadata, {Duration? duration})
    : this(kind: MediaKind.video, metadata: metadata, duration: duration);

  final MediaKind kind;

  final Map<String, dynamic> metadata;

  final Duration? duration;

  String get id => '${metadata['id']}';
  String get filename => '${metadata['filename'] ?? 'Attachment'}';
  bool get isVideo => kind == MediaKind.video;
  int? get sizeBytes => (metadata['sizeBytes'] as num?)?.toInt();

  Size? get pixelSize {
    final width = (metadata['width'] as num?)?.toDouble();
    final height = (metadata['height'] as num?)?.toDouble();
    return width != null &&
            height != null &&
            width > 0 &&
            height > 0 &&
            width.isFinite &&
            height.isFinite
        ? Size(width, height)
        : null;
  }
}

class MediaMessageInfo {
  const MediaMessageInfo({this.sender, this.time, this.text});

  final String? sender;

  final String? time;

  final String? text;

  String? get caption {
    final value = text?.trim();
    return value == null || value.isEmpty ? null : value;
  }
}
