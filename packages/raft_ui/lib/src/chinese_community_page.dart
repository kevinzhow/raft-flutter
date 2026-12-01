import 'package:flutter/material.dart';

import 'css_pixel_snap.dart';
import 'design_primitives.dart';
import 'localization.dart';
import 'theme.dart';

enum RaftChineseCommunityQr { loading, image, unavailable }

class RaftChineseCommunityPage extends StatelessWidget {
  const RaftChineseCommunityPage({
    super.key,
    required this.state,
    this.image,
    this.unavailable = '',
    this.leading,
  });
  final RaftChineseCommunityQr state;

  final Widget? image;

  final String unavailable;

  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final safe = MediaQuery.paddingOf(context);
    final wide = MediaQuery.sizeOf(context).width >= 640;

    final box = AspectRatio(
      aspectRatio: 1,
      child: Container(
        key: const ValueKey('chinese-community-qr-box'),
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: t.canvas,
          border: Border.all(color: t.semantic.lineMuted, width: t.border),
          borderRadius: BorderRadius.circular(6),
        ),
        child: switch (state) {
          RaftChineseCommunityQr.loading => Container(
            key: const ValueKey('chinese-community-qr-loading'),
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              color: t.colors['fill-muted'] ?? t.semantic.lineMuted,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          RaftChineseCommunityQr.image => SizedBox.expand(
            key: const ValueKey('chinese-community-qr-image'),
            child: image,
          ),
          RaftChineseCommunityQr.unavailable => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Semantics(
              liveRegion: true,
              child: Text(
                raftText(context, unavailable),
                key: const ValueKey('chinese-community-qr-missing'),
                textAlign: TextAlign.center,
                style: RaftTypography.heading(
                  t,
                  size: 14,
                  line: 20,
                  weight: FontWeight.w600,
                  color: t.muted,
                ),
              ),
            ),
          ),
        },
      ),
    );
    final card = Semantics(
      container: true,
      label: raftText(context, 'WeChat QR code'),
      child: Container(
        key: const ValueKey('chinese-community-card'),
        constraints: const BoxConstraints(maxWidth: 320),
        padding: EdgeInsets.all(wide ? 16 : 12),
        decoration: BoxDecoration(
          color: t.panel,
          border: Border.all(color: t.semantic.lineMuted, width: t.border),
          borderRadius: BorderRadius.circular(8),
          boxShadow: t.themeShadows.md.paintOrder,
        ),
        child: box,
      ),
    );
    return Material(
      color: t.canvas,
      child: DefaultTextStyle.merge(
        style: TextStyle(
          fontFamily: t.headingFont,
          color: t.semantic.foreground,
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16 + safe.left,
                  safe.top,
                  16 + safe.right,
                  safe.bottom + 16,
                ),
                child: Center(
                  child: SingleChildScrollView(
                    primary: false,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 384),
                      child: RaftCssPixelSnap(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                raftText(context, 'Scan the QR code to join'),
                                textAlign: TextAlign.center,
                                style: RaftTypography.heading(
                                  t,
                                  size: wide ? 30 : 24,
                                  line: wide ? 36 : 32,
                                  weight: RaftTypography.black(t),
                                  color: t.strong,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            card,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (leading != null)
              Positioned(
                left: 8 + safe.left,
                top: 8 + safe.top,
                child: leading!,
              ),
          ],
        ),
      ),
    );
  }
}
