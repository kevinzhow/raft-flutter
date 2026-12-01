import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'design_primitives.dart';
import 'theme.dart';

@immutable
class RaftTitleBarRecipe {
  const RaftTitleBarRecipe(this.tokens);

  final RaftTokens tokens;

  Color get background => RaftRailRecipe(tokens, viewportHeight: 0).background;

  Color get foreground =>
      tokens.colors['foreground-on-frame'] ??
      RaftRailRecipe(tokens, viewportHeight: 0).foreground;

  Color get rule => RaftRailRecipe(tokens, viewportHeight: 0).border.color;

  double get ruleWidth => tokens.border;
}

class RaftDesktopTitleStrip extends StatelessWidget {
  const RaftDesktopTitleStrip({
    super.key,
    required this.height,
    this.title,
    this.onDragStart,
    this.onDoubleTap,
  });

  final double height;

  final Widget? title;

  final VoidCallback? onDragStart;

  final VoidCallback? onDoubleTap;

  @override
  Widget build(BuildContext context) {
    final recipe = RaftTitleBarRecipe(RaftTokens.of(context));
    final drag = GestureDetector(
      key: const Key('desktop-title-drag'),
      behavior: HitTestBehavior.opaque,
      onPanStart: onDragStart == null ? null : (_) => onDragStart!(),
      onDoubleTap: onDoubleTap,
      child: DecoratedBox(
        key: const Key('desktop-title-strip'),
        child: title == null
            ? null
            : Padding(
                padding: EdgeInsets.only(bottom: recipe.ruleWidth),
                child: title,
              ),
        decoration: BoxDecoration(
          color: recipe.background,
          border: Border(
            bottom: BorderSide(color: recipe.rule, width: recipe.ruleWidth),
          ),
        ),
      ),
    );
    final preserveTextFieldFocus =
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.macOS &&
        onDragStart != null;
    return SizedBox(
      height: height,
      child: ExcludeSemantics(
        child: preserveTextFieldFocus ? TextFieldTapRegion(child: drag) : drag,
      ),
    );
  }
}

class RaftDesktopTitleBar extends StatelessWidget {
  const RaftDesktopTitleBar({
    super.key,
    required this.height,
    required this.child,
    this.title,
    this.fullscreen = false,
    this.onDragStart,
    this.onDoubleTap,
  });

  final double height;

  final Widget? title;
  final bool fullscreen;
  final VoidCallback? onDragStart;
  final VoidCallback? onDoubleTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (fullscreen || !(height > 0)) return child;
    final media = MediaQuery.of(context);
    final remaining = media.size.height - height;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftDesktopTitleStrip(
          height: height,
          title: title,
          onDragStart: onDragStart,
          onDoubleTap: onDoubleTap,
        ),
        Expanded(
          child: MediaQuery(
            data: media.copyWith(
              size: Size(media.size.width, remaining < 0 ? 0 : remaining),
            ),
            child: child,
          ),
        ),
      ],
    );
  }
}
