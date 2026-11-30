import 'package:collection/collection.dart';
import 'package:media_kit/src/models/playable.dart';
import 'package:media_kit/src/models/media/media.dart';

class Playlist extends Playable {
  final List<Media> medias;

  final int index;

  const Playlist(this.medias, {this.index = 0});

  Playlist copyWith({List<Media>? medias, int? index}) {
    return Playlist(medias ?? this.medias, index: index ?? this.index);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Playlist &&
          ListEquality().equals(medias, other.medias) &&
          index == other.index;

  @override
  int get hashCode => ListEquality().hash(medias) ^ index.hashCode;

  @override
  String toString() => 'Playlist(medias: $medias, index: $index)';
}
