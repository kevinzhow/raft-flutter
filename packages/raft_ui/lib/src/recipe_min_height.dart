import 'package:flutter/widgets.dart';

import 'text_scaling.dart' show RaftScaled;

class RaftMinHeightBox extends StatelessWidget {
  const RaftMinHeightBox({super.key, required this.height, this.child});
  final double height;
  final Widget? child;

  @override
  Widget build(BuildContext context) => RaftScaled.grows(context)
      ? ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: child,
        )
      : SizedBox(height: height, child: child);
}
