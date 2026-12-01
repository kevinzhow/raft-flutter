import 'package:flutter/widgets.dart';

import 'dialog_card.dart';
import 'icons.dart';
import 'recipes/button_variants.g.dart';

class RaftNewUpdatesButton extends StatelessWidget {
  const RaftNewUpdatesButton({super.key, required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Positioned(
    top: 0,
    left: 0,
    right: 0,
    child: Center(
      child: RaftRecipeButton(
        label: label,
        glyph: RaftGlyph.arrowUp,
        glyphSize: 14,
        variant: RaftButtonRecipeVariant.outline,
        size: RaftButtonRecipeSize.sm,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        textStep: (12, 16),
        gap: 6,
        onPressed: onPressed,
      ),
    ),
  );
}
