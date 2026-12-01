import 'package:flutter_timezone/flutter_timezone.dart';

Future<String?> readDeviceTimezone() async {
  try {
    final zone = await FlutterTimezone.getLocalTimezone().timeout(
      const Duration(milliseconds: 500),
    );
    final name = zone.identifier.trim();
    return name.isEmpty || name == 'Etc/Unknown' ? null : name;
  } catch (_) {
    return null;
  }
}
