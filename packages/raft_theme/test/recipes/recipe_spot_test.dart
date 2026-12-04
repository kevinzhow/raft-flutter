import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_theme/recipes.dart';
import 'package:raft_theme/raft_theme.dart';

// Spot values of the Raft recipe set (raft-ui 0.7.0, no `theme` axis).
void main() {
  final sourceTokens = RaftThemeRecipeTokens(
    builtInRaftTheme.resolve(dark: false),
    bindComponents: false,
  );
  group('Button recipe', () {
    RaftSlotStyle button({
      RaftButtonRecipeVariant? variant,
      RaftButtonRecipeSize? size,
      Set<String> states = const {},
    }) => RaftButtonRecipe.resolve(
      variant: variant,
      size: size,
      states: RaftRecipeStates(states),
    ).root;

    test('md metrics', () {
      final root = button(size: RaftButtonRecipeSize.md);
      expect(root.height, 32);
      expect(root.padding.horizontal, 24);
      expect(root.fontSize, 13);
      expect(root.fontWeight, FontWeight.w700);
      expect(root.borderRadius, BorderRadius.circular(8));
      expect(root.borderWidth, const EdgeInsets.all(1.5));
    });

    test('the default size is md', () {
      expect(button().height, 32);
    });

    test('md height respects source density and the active base token', () {
      const tokens = RaftModeValues(geometry: {'css.control-height-small': 37});
      for (final (width, flags, sourceHeight, themeHeight) in [
        (767.0, {'pointer-fine'}, 32.0, 37.0),
        (768.0, {'pointer-coarse'}, 32.0, 37.0),
        (768.0, {'pointer-fine'}, 34.0, 34.0),
      ]) {
        final states = RaftRecipeStates(flags, width);
        expect(
          RaftButtonRecipe.resolve(states: states).root.height,
          sourceHeight,
        );
        expect(
          RaftButtonRecipe.resolve(
            states: states,
            tokens: RaftThemeRecipeTokens(tokens),
          ).root.height,
          themeHeight,
        );
      }
    });

    test(
      'primary is a sticker: attention fill inside a sticker-ink border',
      () {
        final root = button(variant: RaftButtonRecipeVariant.primary);
        expect(root.backgroundColor?.tokenName, 'attention400');
        expect(root.borderColor?.tokenName, 'stickerInk');
      },
    );

    test('outline sits on the card layer with a strong line', () {
      final root = button(variant: RaftButtonRecipeVariant.outline);
      expect(root.backgroundColor?.tokenName, 'layerCard');
      expect(root.borderColor?.tokenName, 'lineStrong');
    });

    test('disabled swaps to the muted fill instead of fading', () {
      final root = button(
        variant: RaftButtonRecipeVariant.primary,
        states: {RaftRecipeStates.disabled},
      );
      expect(root.backgroundColor?.tokenName, 'fillMuted');
      expect(root.opacity, 1);
    });
  });

  test('Input: touch control radius comes from published control-radius', () {
    final root = RaftInputRecipe.resolve(tokens: sourceTokens).root;
    expect(root.borderRadius, BorderRadius.circular(10));
    expect(root.borderWidth, const EdgeInsets.all(1.5));
    expect(root.borderColor?.tokenName, 'lineField');
    expect(root.backgroundColor?.tokenName, 'layerCard');
  });

  test('Card: 10px radius, hairline border, no shadow', () {
    final root = RaftCardRecipe.resolve().root;
    expect(root.borderRadius, BorderRadius.circular(10));
    expect(root.borderWidth, const EdgeInsets.all(1));
    expect(root.borderColor?.tokenName, 'lineHairline');
    expect(root.boxShadow, isEmpty);
  });

  test('Badge: 4px sticker, bold 12px', () {
    final root = RaftBadgeRecipe.resolve().root;
    expect(root.borderRadius, BorderRadius.circular(4));
    expect(root.fontSize, 12);
    expect(root.fontWeight, FontWeight.w700);
  });

  test('Switch: 50x30 track', () {
    final root = RaftSwitchRecipe.resolve(tokens: sourceTokens).root;
    expect(root.width, 50);
    expect(root.height, 30);
  });

  test('every recipe resolves its default combination', () {
    for (final MapEntry(key: name, value: resolve) in raftRecipes.entries) {
      expect(resolve(const {}), isNotEmpty, reason: name);
    }
  });
}
