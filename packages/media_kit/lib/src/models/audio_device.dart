class AudioDevice {
  final String name, description;
  const AudioDevice(this.name, this.description);
  factory AudioDevice.auto() => const AudioDevice('auto', '');
  @override
  bool operator ==(Object other) => other is AudioDevice && other.name == name;
  @override
  int get hashCode => name.hashCode;
  @override
  String toString() => 'AudioDevice($name, $description)';
}
