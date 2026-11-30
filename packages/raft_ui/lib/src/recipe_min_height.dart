import 'package:flutter/widgets.dart';

import 'text_scaling.dart' show RaftScaled;

/// A box of [height] at the default text size that is a minimum height (and
/// grows with its child) once the text is larger.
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
