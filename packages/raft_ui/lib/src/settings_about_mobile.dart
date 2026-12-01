import 'package:flutter/material.dart';

import 'design_primitives.dart'
    show RaftTextLink, RaftTextLinkVariant, RaftTypography;
import 'icons.dart';
import 'link_scope.dart';
import 'localization.dart';
import 'qr_code.dart';
import 'raft/button.dart' show RaftButton, RaftButtonSize, RaftButtonVariant;
import 'raft/ui_tokens.dart';
import 'theme.dart';
import 'token_geometry.dart';
import 'tokens/raft_tokens.g.dart' show RaftTypeScale;

@immutable
class RaftAboutMobileApp {
  const RaftAboutMobileApp({
    required this.onAndroid,
    required this.onIos,
    this.qrUrl,
  });
  final VoidCallback onAndroid, onIos;

  final String? qrUrl;
}

const raftGooglePlayUrl =
    'https://play.google.com/store/apps/details?id=build.raft.app';

const raftSourceUrl = 'https://github.com/botiverse/raft-source';

const raftSourceLicense = 'Raft License';

class RaftAboutSourceCode extends StatelessWidget {
  const RaftAboutSourceCode({super.key});

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final open = RaftLinkScope.handlerOf(context);
    final mono = t.typeSlot('mono-meta');
    return Wrap(
      key: const ValueKey('settings-about-source-code'),
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        RaftTextLink(
          key: const ValueKey('settings-about-source-code-link'),
          label: raftText(context, 'Source code'),
          variant: RaftTextLinkVariant.strong,
          scale: RaftTypeScale.footnote,
          external: true,
          externalLabel: raftText(context, '(opens in a new tab)'),
          onPressed: open == null ? null : () => open(raftSourceUrl),
        ),
        Text(
          raftSourceLicense,
          style: RaftTypography.mono(
            t,
            size: mono.fontSize,
            line: mono.lineHeight,
          ),
        ),
      ],
    );
  }
}

enum _Phone { android, ios }

_Phone? _phoneOf(TargetPlatform platform) => switch (platform) {
  TargetPlatform.android => _Phone.android,
  TargetPlatform.iOS => _Phone.ios,
  _ => null,
};

class RaftAboutMobileDownloads extends StatelessWidget {
  const RaftAboutMobileDownloads({super.key, required this.app});
  final RaftAboutMobileApp app;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final open = RaftLinkScope.handlerOf(context);
    final phone = _phoneOf(Theme.of(context).platform);
    final ios = _Target(
      key: 'mobile-download-ios',
      label: raftText(context, 'Download on the App Store'),
      store: true,
      onPressed: app.onIos,
    );
    final googlePlay = _Target(
      key: 'mobile-download-google-play',
      label: raftText(context, 'Get it on Google Play'),
      store: true,
      onPressed: open == null ? null : () => open(raftGooglePlayUrl),
    );
    final apk = _Target(
      key: 'mobile-download-android',
      label: raftText(context, 'Download Android APK'),
      store: false,
      onPressed: app.onAndroid,
    );
    final links = Wrap(
      key: const ValueKey('mobile-download-links'),
      spacing: 16,
      runSpacing: 4,
      children: [
        for (final target in switch (phone) {
          _Phone.android => [ios, apk],
          _Phone.ios => [googlePlay, apk],
          null => [ios, googlePlay, apk],
        })
          target.link(context),
      ],
    );
    if (phone != null) {
      final store = phone == _Phone.android ? googlePlay : ios;
      return Column(
        key: ValueKey('mobile-download-${phone.name}'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RaftButton(
            key: ValueKey(store.key),
            label: store.label,
            trailingGlyph: RaftGlyph.arrowUpRight,
            uiVariant: RaftButtonVariant.standard,
            uiSize: RaftButtonSize.md,
            onPressed: store.onPressed,
          ),
          const SizedBox(height: 12),
          links,
        ],
      );
    }
    final callout = t.typeSlot('callout');
    return Column(
      key: const ValueKey('mobile-download-computer'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          key: const ValueKey('mobile-download-qr-block'),
          children: [
            if (app.qrUrl != null) ...[
              RaftMobileDownloadQr(url: app.qrUrl!),
              const SizedBox(width: 16),
            ],
            Expanded(
              child: Text(
                raftText(context, "Scan with your phone's camera."),
                style: RaftTypography.inherited(
                  t,
                  size: callout.fontSize,
                  line: callout.lineHeight,
                  color: t.ui.foreground,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        links,
      ],
    );
  }
}

class _Target {
  const _Target({
    required this.key,
    required this.label,
    required this.store,
    required this.onPressed,
  });
  final String key, label;

  final bool store;
  final VoidCallback? onPressed;

  Widget link(BuildContext context) => RaftTextLink(
    key: ValueKey(key),
    label: label,
    scale: RaftTypeScale.footnote,
    external: store,
    download: !store,
    externalLabel: store ? raftText(context, '(opens in a new tab)') : null,
    onPressed: onPressed,
  );
}

class RaftMobileDownloadQr extends StatelessWidget {
  const RaftMobileDownloadQr({super.key, required this.url});
  final String url;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final matrix = RaftQrMatrix.encode(url);
    return ExcludeSemantics(
      child: Container(
        key: const ValueKey('mobile-download-qr'),
        width: 112,
        height: 112,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: t.colors['sticker-paper'],
          border: Border.all(color: t.colors['line-hairline']!),
          borderRadius: t.corner('radius.sticker', fallback: 4),
        ),
        child: CustomPaint(
          painter: RaftQrCodePainter(matrix, t.colors['sticker-ink']!),
        ),
      ),
    );
  }
}
