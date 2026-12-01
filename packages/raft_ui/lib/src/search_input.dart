import 'package:flutter/material.dart';

import 'css_pixel_snap.dart';
import 'form_controls.dart';
import 'icons.dart';
import 'input_group_size.dart';
import 'raft/css_box.dart';
import 'space.dart';

class RaftSearchInput extends StatelessWidget {
  const RaftSearchInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.clearLabel,
    required this.onClear,
    this.onChanged,
    this.onSubmitted,
    this.showEscape = false,
    this.matchCssBorderScale = false,
    this.phoneTabRoot = false,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint, clearLabel;
  final VoidCallback onClear;
  final ValueChanged<String>? onChanged, onSubmitted;
  final bool showEscape, matchCssBorderScale;

  final bool phoneTabRoot;
  static const phoneTabInset = RaftSpace.x5;

  @override
  Widget build(BuildContext context) {
    final field = RaftInputGroup(
      size: phoneTabRoot ? RaftInputGroupRecipeSize.lg : null,
      snapLikeBlink: phoneTabRoot,
      snapBorderToDevicePixels: !matchCssBorderScale,
      useEmbeddedControlRecipe: true,
      leading: const RaftInputGroupAddon.icon(RaftGlyph.search),
      controller: controller,
      focusNode: focusNode,
      hintText: hint,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      clearLabel: clearLabel,
      onClear: onClear,
      kbd: showEscape ? 'Esc' : null,
    );
    if (phoneTabRoot) return field;
    return RaftCssPixelSnap(
      devicePixelRatio:
          matchCssBorderScale && RaftBorderSnap.emulatedDeviceScaleFactor
          ? 1
          : null,
      child: field,
    );
  }
}
