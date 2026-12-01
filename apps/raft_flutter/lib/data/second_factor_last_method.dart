import 'package:raft_client/raft_client.dart';

import 'device_preferences.dart';

const secondFactorLastMethodKey = 'raft.second-factor.last-method';

void rememberSecondFactorMethod(SecondFactorMethod method) {
  try {
    DevicePreferences.current?.setString(
      secondFactorLastMethodKey,
      method.wire,
    );
  } catch (_) {}
}

SecondFactorMethod? initialSecondFactorMethod(
  List<SecondFactorMethod> methods,
) {
  String? last;
  try {
    last = DevicePreferences.current?.getString(secondFactorLastMethodKey);
  } catch (_) {
    last = null;
  }
  for (final method in methods) {
    if (method.wire == last) return method;
  }
  return methods.firstOrNull;
}
