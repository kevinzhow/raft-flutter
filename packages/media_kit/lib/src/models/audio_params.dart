class AudioParams {
  final String? format, channels, hrChannels;
  final int? sampleRate, channelCount;
  const AudioParams({
    this.format,
    this.sampleRate,
    this.channels,
    this.channelCount,
    this.hrChannels,
  });
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AudioParams &&
          other.format == format &&
          other.sampleRate == sampleRate &&
          other.channels == channels &&
          other.channelCount == channelCount &&
          other.hrChannels == hrChannels);
  @override
  int get hashCode =>
      Object.hash(format, sampleRate, channels, channelCount, hrChannels);
  @override
  String toString() =>
      'AudioParams(format: $format, sampleRate: $sampleRate, channels: $channels, channelCount: $channelCount, hrChannels: $hrChannels)';
}
