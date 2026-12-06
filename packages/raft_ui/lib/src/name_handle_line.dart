import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// A person's name and then their `@handle` on one line (Web: a `truncate`
/// name span and a handle span in a `min-w-0` flex row). The name gives way
/// first, all the way to nothing; only then does the handle give way, so the
/// line never overflows. Both are single-line texts that end in an ellipsis.
class NameHandleLine extends StatelessWidget {
  const NameHandleLine({
    super.key,
    required this.name,
    required this.handle,
    this.gap = 8,
  });

  final Widget name, handle;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: name),
        SizedBox(width: gap),
        // Laid out before the name: it keeps its width while the name can
        // still give way, and is capped at the whole line past that.
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: math.max(0, box.maxWidth - gap),
          ),
          child: handle,
        ),
      ],
    ),
  );
}
