import 'package:flutter/widgets.dart';

import 'human_login.dart';

class HumanLoginScope extends InheritedWidget {
  const HumanLoginScope({super.key, required this.api, required super.child});
  final HumanLoginApi? api;

  static HumanLoginApi? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<HumanLoginScope>()?.api;

  @override
  bool updateShouldNotify(HumanLoginScope oldWidget) => false;
}
