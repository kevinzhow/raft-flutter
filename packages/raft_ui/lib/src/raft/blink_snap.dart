import 'package:flutter/widgets.dart';

import '../css_pixel_snap.dart';
import 'css_box.dart';

class RaftBlinkSnap extends StatelessWidget {
  const RaftBlinkSnap({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!RaftBorderSnap.emulatedDeviceScaleFactor) {
      return RaftCssPixelSnap(child: child);
    }
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(devicePixelRatio: 1),
      child: RaftCssPixelSnap(child: child),
    );
  }
}
