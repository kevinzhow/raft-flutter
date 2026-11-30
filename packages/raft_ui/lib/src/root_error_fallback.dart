import 'package:flutter/material.dart';

import 'components.dart';
import 'css_pixel_snap.dart';
import 'design_primitives.dart';
import 'localization.dart';
import 'raft/ui_tokens.dart';
import 'raft_selection_area.dart';
import 'recipes/button_variants.g.dart';
import 'theme.dart';

class RaftRootErrorFallback extends StatelessWidget {
  const RaftRootErrorFallback({
    super.key,
    required this.message,
    required this.onReload,
    this.stack,
    this.componentStack,
    this.componentStackOpen = true,
  });

  final String message;
  final bool componentStackOpen;
  final String? stack;
  final String? componentStack;
  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final safe = MediaQuery.paddingOf(context);
    final c = t.colors;
    final hasStack = stack != null && stack!.isNotEmpty;
    final hasComponents = componentStack != null && componentStack!.isNotEmpty;

    Widget code(Widget child) => Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: c['layer-code'],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: t.ui.lineHairline),
      ),
      child: child,
    );

    TextStyle mono({Color? color}) => RaftTypography.mono(
      t,
      size: 13,
      line: 20,
      color: color ?? c['foreground'],
    );

    Widget disclosure(String key, String title, String body, bool open) =>
        KeyedSubtree(
          key: ValueKey(key),
          child: code(
            _WebDisclosure(
              title: title,
              body: body,
              open: open,
              mono: mono(color: c['foreground-muted']),
              summary: RaftTypography.body(
                t,
                size: 13,
                line: 18,
                weight: FontWeight.w600,
                color: c['foreground'],
              ),
              marker: t.ui.foreground,
            ),
          ),
        );

    final card = Container(
      key: const ValueKey('root-error-card'),
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c['layer-popover'],
        borderRadius: BorderRadius.circular(
          t.size('radius.dialog', fallback: 16),
        ),
        border: Border.all(color: t.ui.lineSeam),
        boxShadow: t.themeShadows.lg.paintOrder,
      ),
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                raftText(context, 'Something went wrong'),
                style: RaftTypography.body(
                  t,
                  size: 17,
                  line: 22,
                  weight: FontWeight.w700,
                  color: c['foreground'],
                ),
              ),
            ),
            if (message.isNotEmpty)
              KeyedSubtree(
                key: const ValueKey('root-error-message'),
                child: code(Text(message, style: mono())),
              ),
            if (hasStack)
              disclosure(
                'root-error-stack',
                raftText(context, 'Stack trace'),
                stack!,
                false,
              ),
            if (hasComponents)
              disclosure(
                'root-error-component-stack',
                raftText(context, 'Component stack'),
                componentStack!,
                componentStackOpen,
              ),
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerRight,
              child: RaftButton(
                key: const ValueKey('root-error-reload'),
                label: raftText(context, 'Reload app'),
                variant: RaftControlVariant.accent,
                size: RaftButtonRecipeSize.lg,
                onPressed: onReload,
              ),
            ),
          ],
        ),
      ),
    );

    return Material(
      color: c['layer-canvas'],
      child: DefaultTextStyle.merge(
        style: TextStyle(fontFamily: t.bodyFont, color: c['foreground']),
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            primary: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: box.hasBoundedHeight ? box.maxHeight : 0,
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  24 + safe.left,
                  24 + safe.top,
                  24 + safe.right,
                  24 + safe.bottom,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 672),
                    child: RaftCssPixelSnap(
                      child: RaftSelectionArea(child: card),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WebDisclosure extends StatefulWidget {
  const _WebDisclosure({
    required this.title,
    required this.body,
    required this.open,
    required this.mono,
    required this.summary,
    required this.marker,
  });
  final String title, body;
  final bool open;
  final TextStyle mono, summary;
  final Color marker;

  @override
  State<_WebDisclosure> createState() => _WebDisclosureState();
}

class _WebDisclosureState extends State<_WebDisclosure> {
  late bool open = widget.open;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      RaftInteractive(
        semanticLabel: widget.title,
        onPressed: () => setState(() => open = !open),
        builder: (context, state) => Opacity(
          opacity: state.pressed ? .6 : 1,
          child: Row(
            children: [
              SizedBox(
                width: 13,
                height: 18,
                child: CustomPaint(
                  painter: _DisclosureMarker(open: open, color: widget.marker),
                ),
              ),
              Expanded(child: Text(widget.title, style: widget.summary)),
            ],
          ),
        ),
      ),
      if (open) ...[
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 192),
          child: SingleChildScrollView(
            primary: false,
            child: Text(widget.body, style: widget.mono),
          ),
        ),
      ],
    ],
  );
}

class _DisclosureMarker extends CustomPainter {
  const _DisclosureMarker({required this.open, required this.color});
  final bool open;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final top = (size.height - 7) / 2;
    final path = Path();
    if (open) {
      path
        ..moveTo(0, top + .5)
        ..lineTo(7, top + .5)
        ..lineTo(3.5, top + 7);
    } else {
      path
        ..moveTo(0, top)
        ..lineTo(7, top + 3.5)
        ..lineTo(0, top + 7);
    }
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_DisclosureMarker old) =>
      old.open != open || old.color != color;
}
