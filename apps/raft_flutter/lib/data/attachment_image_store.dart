import 'dart:typed_data';

class AttachmentImageStoreKey {
  const AttachmentImageStoreKey({
    required this.identity,
    required this.channelId,
    required this.entry,
  });
  final String identity, channelId, entry;
}

abstract interface class AttachmentImageByteStore {
  Future<Uint8List?> read(AttachmentImageStoreKey key);
  Future<void> write(AttachmentImageStoreKey key, Uint8List bytes);
  Future<void> remove(AttachmentImageStoreKey key);
  Future<void> purgeChannel(String identity, String channelId);
  Future<void> purgeIdentity(String identity);
}
