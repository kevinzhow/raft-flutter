import 'dart:math' as math;

import 'hover_region.dart';

import 'package:flutter/material.dart';

import 'design_primitives.dart';
import 'icons.dart';
import 'localization.dart';
import 'media_browser.dart' show RaftMediaHero, raftMediaDuration;
import 'recipe_surface.dart';
import 'recipes/message_video_preview.g.dart';
import 'text_scaling.dart';
import 'video_controls.dart';
import 'theme.dart';
import 'tooltip.dart';

enum RaftInlineMediaState { idle, loading, failed, ready }

class RaftInlineVideo extends StatefulWidget {
  const RaftInlineVideo({
    super.key,
    required this.state,
    required this.filename,
    this.video,
    this.poster,
    this.playing = false,
    this.buffering = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.volume = 100,
    this.touch,
    this.onTogglePlay,
    this.onSeek,
    this.onVolume,
    this.onOpenPreview,
    this.onDownload,
    this.failureMessage,
    this.onRetry,
    this.onNetworkSettings,
  });
  final RaftInlineMediaState state;
  final String filename;

  final String? failureMessage;

  final VoidCallback? onRetry, onNetworkSettings;

  final Widget? video;

  final Widget? poster;
  final bool playing, buffering;
  final Duration position, duration;

  final double volume;

  final bool? touch;
  final VoidCallback? onTogglePlay, onOpenPreview, onDownload;
  final ValueChanged<Duration>? onSeek;

  final ValueChanged<double>? onVolume;

  @override
  State<RaftInlineVideo> createState() => _RaftInlineVideoState();
}

class _RaftInlineVideoState extends State<RaftInlineVideo> {
  bool actionHovered = false;

  bool get ready =>
      widget.state == RaftInlineMediaState.ready && widget.video != null;

  Widget _failedBody(BuildContext context, RaftTokens t) {
    TextStyle style(double alpha, FontWeight weight) => TextStyle(
      fontFamily: t.headingFont,
      fontSize: 12,
      height: 16 / 12,
      fontWeight: weight,
      color: Colors.white.withValues(alpha: alpha),
    );
    Widget link(
      Key key,
      RaftGlyph glyph,
      String label,
      VoidCallback? onTap,
    ) => GestureDetector(
      key: key,
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          RaftIcon(glyph, size: 13, color: Colors.white.withValues(alpha: .75)),
          Text(raftText(context, label), style: style(.75, FontWeight.w400)),
        ],
      ),
    );
    final extra = widget.onRetry != null || widget.onNetworkSettings != null;
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: (extra ? 8 : 12),
      children: [
        if (!extra)
          const RaftIcon(
            RaftGlyph.alertTriangle,
            size: 24,
            color: Colors.white,
          ),
        Text(
          widget.failureMessage ??
              raftText(
                context,
                'This video may use a codec this browser cannot preview.',
              ),
          textAlign: TextAlign.center,
          style: style(1, FontWeight.w500),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            if (widget.onRetry != null)
              link(
                const Key('inline-video-retry'),
                RaftGlyph.refreshCw,
                'Retry',
                widget.onRetry,
              ),
            if (widget.onNetworkSettings != null)
              link(
                const Key('inline-video-network-settings'),
                RaftGlyph.network,
                'Network Settings',
                widget.onNetworkSettings,
              ),
            link(
              const Key('inline-video-download'),
              RaftGlyph.download,
              'Download to View',
              widget.onDownload,
            ),
          ],
        ),
      ],
    );
    if (!extra) return body;
    return LayoutBuilder(
      builder: (context, constraints) => FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(width: constraints.maxWidth, child: body),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), rt = t.recipeTokens;
    final s = RaftMessageVideoPreviewRecipe.resolve(
      states: t.recipeStates(),
      tokens: rt,
    );
    final action = RaftMessageVideoPreviewRecipe.resolve(
      states: t.recipeStates(hovered: actionHovered),
      tokens: rt,
    ).action;
    final openLabel = raftFormat(context, 'Open {filename} in Preview', {
      'filename': widget.filename,
    });
    final Widget fallback = switch (widget.state) {
      RaftInlineMediaState.ready when widget.video != null => widget.video!,
      RaftInlineMediaState.loading => const Center(
        child: RaftSpinner(size: 24, inverse: true),
      ),
      RaftInlineMediaState.failed => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 256),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _failedBody(context, t),
          ),
        ),
      ),
      _ => Center(
        child: RaftIcon(
          RaftGlyph.play,
          size: 32,
          color: Colors.white.withValues(alpha: .8),
        ),
      ),
    };
    final interactive = widget.state != RaftInlineMediaState.failed;
    return _inlineCardFrame(
      context,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cardWidth = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 448.0;
          return SizedBox(
            width: cardWidth,
            height: (cardWidth * 9 / 16).roundToDouble(),
            child: RaftRecipeBox(
              key: const Key('inline-video'),
              style: s.root,
              tokens: rt,
              clip: true,
              child: RaftVideoOverlay(
                filename: widget.filename,
                interactive: interactive,
                ready: ready,
                buffering: widget.buffering,
                playing: widget.playing,
                position: widget.position,
                duration: widget.duration,
                volume: widget.volume,
                touch: widget.touch,
                onTogglePlay: widget.onTogglePlay,
                onSeek: widget.onSeek,
                onVolume: widget.onVolume,
                onOpen: widget.onOpenPreview,
                onDownload: widget.onDownload,
                extra: [
                  if (widget.onOpenPreview != null)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: RaftTooltip(
                        message: openLabel,
                        excludeFromSemantics: true,
                        child: Semantics(
                          button: true,
                          label: openLabel,
                          child: RaftHoverRegion(
                            cursor: SystemMouseCursors.click,
                            onEnter: (_) =>
                                setState(() => actionHovered = true),
                            onExit: (_) =>
                                setState(() => actionHovered = false),
                            child: GestureDetector(
                              key: const Key('inline-video-expand'),
                              behavior: HitTestBehavior.opaque,
                              onTap: widget.onOpenPreview,
                              child: RaftRecipeBox(
                                style: action,
                                tokens: rt,
                                width: 24,
                                height: 24,
                                child: const Center(
                                  child: RaftIcon(RaftGlyph.eye, size: 12),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
                child: ColoredBox(
                  color: Colors.black,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (widget.poster != null &&
                          widget.state != RaftInlineMediaState.failed)
                        widget.poster!,
                      fallback,
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

Widget _inlineCardFrame(
  BuildContext context, {
  required Widget child,
  double maxCardWidth = 448.0,
}) => Align(
  alignment: Alignment.centerLeft,
  child: ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: (MediaQuery.sizeOf(context).width - 112)
          .clamp(0, maxCardWidth)
          .toDouble(),
    ),
    child: child,
  ),
);

enum RaftVideoPreviewFailure { unavailable, unsupported }

class RaftVideoPosterCard extends StatelessWidget {
  const RaftVideoPosterCard({
    super.key,
    required this.filename,
    this.poster,
    this.aspectRatio,
    this.duration,
    this.loading = false,
    this.onOpen,
    this.heroTag,
    this.heroEnabled = false,
    this.maxHeightFraction = .6,
    this.failure,
    this.onRetry,
    this.onDownload,
  });
  final String filename;
  final ImageProvider? poster;

  final RaftVideoPreviewFailure? failure;
  final VoidCallback? onRetry, onDownload;

  final double? aspectRatio;
  final Duration? duration;

  final bool loading;
  final VoidCallback? onOpen;
  final Object? heroTag;
  final bool heroEnabled;
  final double maxHeightFraction;

  static const defaultAspect = 16 / 9;

  static const maxCardWidth = 448.0;

  static Size boxFor(
    double width,
    double? aspectRatio, {
    required double screenHeight,
    double maxHeightFraction = .6,
  }) {
    final aspect =
        aspectRatio != null && aspectRatio.isFinite && aspectRatio > 0
        ? aspectRatio
        : defaultAspect;
    final height = (width / aspect).roundToDouble();
    return Size(width, height.clamp(1.0, screenHeight * maxHeightFraction));
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), rt = t.recipeTokens;
    final s = RaftMessageVideoPreviewRecipe.resolve(
      states: t.recipeStates(),
      tokens: rt,
    );
    final screenHeight = MediaQuery.sizeOf(context).height;
    final label = raftFormat(context, 'Play Video {filename}', {
      'filename': filename,
    });
    return _inlineCardFrame(
      context,
      maxCardWidth: maxCardWidth,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : maxCardWidth;
          final box = boxFor(
            width,
            aspectRatio,
            screenHeight: screenHeight,
            maxHeightFraction: maxHeightFraction,
          );
          return SizedBox(
            width: box.width,
            height: box.height,
            child: RaftInteractive(
              key: const Key('inline-video-poster-card'),
              onPressed: onOpen,
              semanticLabel: label,
              builder: (_, _) => RaftRecipeBox(
                key: const Key('inline-video'),
                style: s.root,
                tokens: rt,
                clip: true,
                child: _picture(context, t, s),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _picture(
    BuildContext context,
    RaftTokens t,
    RaftMessageVideoPreviewRecipeStyle s,
  ) {
    final image = poster;
    final Widget picture = image == null
        ? ColoredBox(
            key: const Key('inline-video-placeholder'),
            color: t.sidebar,
          )
        // ignore: raft_lints/avoid_raw_image_decode -- The provider comes from an AttachmentImageRepository lease: already decoded at the card's size and owned by the repository.
        : Image(
            image: image,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => ColoredBox(color: t.sidebar),
          );
    final Widget stage = heroTag == null
        ? picture
        : RaftMediaHero(
            tag: heroTag!,
            image: image,
            radius: RaftShapes.attachment(t),
            fit: BoxFit.cover,
            enabled: heroEnabled && image != null,
            child: picture,
          );
    final length = duration;
    if (failure != null) return _failed(context, t, s);
    return Stack(
      fit: StackFit.expand,
      children: [
        stage,
        Center(
          child: loading
              ? const RaftSpinner(size: 24, inverse: true)
              : DecoratedBox(
                  key: const Key('inline-video-play'),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .55),
                    shape: BoxShape.circle,
                  ),
                  child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: RaftIcon(
                        RaftGlyph.play,
                        size: 22,
                        color: Colors.white,
                        filled: true,
                      ),
                    ),
                  ),
                ),
        ),
        if (length != null && length > Duration.zero)
          Positioned(
            right: 6,
            bottom: 6,
            child: RaftChrome(
              child: DecoratedBox(
                key: const Key('inline-video-duration'),
                // ds-allow: a scrim over the video picture, white on black like the player's own chrome
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .62),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Text(
                    raftMediaDuration(length),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      height: 16 / 12,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _failed(
    BuildContext context,
    RaftTokens t,
    RaftMessageVideoPreviewRecipeStyle s,
  ) {
    final rt = t.recipeTokens;
    final unsupported = failure == RaftVideoPreviewFailure.unsupported;
    Widget action(
      String label,
      RaftGlyph glyph,
      VoidCallback? onTap,
      String semantic,
    ) => RaftInteractive(
      onPressed: onTap,
      semanticLabel: semantic,
      builder: (_, _) => RaftRecipeBox(
        style: s.failureAction,
        tokens: rt,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [RaftIcon(glyph, size: 13), Text(label)],
        ),
      ),
    );
    final download = action(
      raftText(context, 'Download to view'),
      RaftGlyph.download,
      onDownload,
      raftFormat(context, 'Download {filename}', {'filename': filename}),
    );
    return RaftRecipeBox(
      key: const Key('inline-video-failure'),
      style: s.fallback,
      tokens: rt,
      child: Center(
        child: RaftRecipeBox(
          style: s.failureContent,
          tokens: rt,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              RaftRecipeBox(
                style: s.failureIcon,
                tokens: rt,
                child: const RaftIcon(RaftGlyph.alertTriangle, size: 24),
              ),
              Text(
                unsupported
                    ? raftText(
                        context,
                        'This video may use a codec this browser cannot preview.',
                      )
                    : raftText(context, "Couldn't load this video preview."),
                textAlign: TextAlign.center,
              ),
              if (unsupported)
                download
              else
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  children: [
                    action(
                      raftText(context, 'Retry'),
                      RaftGlyph.rotateCcw,
                      onRetry,
                      raftFormat(context, 'Retry loading {filename}', {
                        'filename': filename,
                      }),
                    ),
                    download,
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

String raftAudioTimestamp(Duration value) {
  final seconds = value.inMilliseconds / 1000;
  if (!seconds.isFinite || seconds <= 0) return '0:00';
  final total = seconds.floor();
  return '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}';
}

class RaftInlineAudio extends StatelessWidget {
  const RaftInlineAudio({
    super.key,
    required this.filename,
    required this.state,
    this.playing = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.volume = 1,
    this.onDownload,
    this.onTogglePlay,
    this.onSeek,
    this.onVolume,
    this.failureMessage,
    this.onRetry,
    this.onNetworkSettings,
  });
  final String filename;
  final RaftInlineMediaState state;
  final bool playing;
  final Duration position, duration;

  final String? failureMessage;

  final double volume;
  final VoidCallback? onDownload, onTogglePlay, onRetry, onNetworkSettings;
  final ValueChanged<Duration>? onSeek;
  final ValueChanged<double>? onVolume;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final downloadLabel = raftFormat(context, 'Download {filename}', {
      'filename': filename,
    });
    final download = state == RaftInlineMediaState.failed || onDownload == null
        ? null
        : RaftTooltip(
            message: downloadLabel,
            excludeFromSemantics: true,
            child: Semantics(
              button: true,
              label: downloadLabel,
              child: GestureDetector(
                key: const Key('audio-download'),
                behavior: HitTestBehavior.opaque,
                onTap: onDownload,
                child: _audioSquareBox(
                  t,
                  28,
                  RaftIcon(RaftGlyph.download, size: 14, color: t.muted),
                ),
              ),
            ),
          );
    final loadingLabel = raftFormat(context, 'Loading {filename}', {
      'filename': filename,
    });
    final metaStyle = _audioHeadingStyle(t, 12, 16, t.muted);
    Widget failedAction(
      Key key,
      RaftGlyph glyph,
      String label,
      VoidCallback? onTap,
    ) => GestureDetector(
      key: key,
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [RaftIcon(glyph, size: 13), Text(raftText(context, label))],
      ),
    );
    final Widget body = switch (state) {
      RaftInlineMediaState.ready => _AudioPlayer(
        filename: filename,
        playing: playing,
        position: position,
        duration: duration,
        volume: volume,
        onTogglePlay: onTogglePlay,
        onSeek: onSeek,
        onVolume: onVolume,
      ),
      RaftInlineMediaState.failed when failureMessage != null => Container(
        key: const Key('audio-failed'),
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: t.colors['layer-inset'],
          border: Border.all(color: t.line),
        ),
        child: DefaultTextStyle.merge(
          style: metaStyle,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Text(failureMessage!, textAlign: TextAlign.center),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 4,
                children: [
                  if (onRetry != null)
                    failedAction(
                      const Key('audio-retry'),
                      RaftGlyph.refreshCw,
                      'Retry',
                      onRetry,
                    ),
                  if (onNetworkSettings != null)
                    failedAction(
                      const Key('audio-network-settings'),
                      RaftGlyph.network,
                      'Network Settings',
                      onNetworkSettings,
                    ),
                  failedAction(
                    const Key('audio-placeholder'),
                    RaftGlyph.download,
                    'Download to View',
                    onDownload,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      _ => GestureDetector(
        key: const Key('audio-placeholder'),
        behavior: HitTestBehavior.opaque,
        onTap: switch (state) {
          RaftInlineMediaState.failed => onDownload,
          RaftInlineMediaState.idle => onTogglePlay,
          _ => null,
        },
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: t.colors['layer-inset'],
            border: Border.all(color: t.line),
          ),
          child: DefaultTextStyle.merge(
            style: metaStyle,
            child: switch (state) {
              RaftInlineMediaState.loading => Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [const RaftSpinner(size: 12), Text(loadingLabel)],
              ),
              RaftInlineMediaState.failed => Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  const RaftIcon(RaftGlyph.download, size: 13),
                  Text(raftText(context, 'Download to View')),
                ],
              ),
              _ => Text(loadingLabel),
            },
          ),
        ),
      ),
    };
    return _inlineCardFrame(
      context,
      child: Container(
        key: const Key('inline-audio'),
        width: double.infinity,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: t.panel,
          border: Border.all(color: t.line),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _audioHeader(
              context,
              t,
              filename: filename,
              iconBoxSize: 32,
              iconSize: 16,
              gap: 8,
              bottomPadding: 8,
              subtitleColor: t.colors['foreground-hint'],
              tooltipFilename: true,
              trailing: download,
            ),
            body,
          ],
        ),
      ),
    );
  }
}

class RaftAudioPreview extends StatelessWidget {
  const RaftAudioPreview({
    super.key,
    required this.filename,
    this.playing = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.volume = 1,
    this.onTogglePlay,
    this.onSeek,
    this.onVolume,
  });
  final String filename;
  final bool playing;
  final Duration position, duration;

  final double volume;
  final VoidCallback? onTogglePlay;
  final ValueChanged<Duration>? onSeek;
  final ValueChanged<double>? onVolume;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: constraints.hasBoundedHeight
                ? math.max(0.0, constraints.maxHeight - 32)
                : 0,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 576),
              child: Container(
                key: const Key('audio-preview'),
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: t.panel,
                  border: Border.all(color: t.line),
                  boxShadow: t.themeShadows.sm.outer,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _audioHeader(
                      context,
                      t,
                      filename: filename,
                      iconBoxSize: 40,
                      iconSize: 20,
                      gap: 12,
                      bottomPadding: 12,
                      subtitleColor: t.muted,
                    ),
                    _AudioPlayer(
                      filename: filename,
                      playing: playing,
                      position: position,
                      duration: duration,
                      volume: volume,
                      onTogglePlay: onTogglePlay,
                      onSeek: onSeek,
                      onVolume: onVolume,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

TextStyle _audioHeadingStyle(
  RaftTokens t,
  double size,
  double lineHeight,
  Color? color,
) => TextStyle(
  fontFamily: t.headingFont,
  fontSize: size,
  height: lineHeight / size,
  fontWeight: FontWeight.w700,
  color: color,
);

Widget _audioSquareBox(RaftTokens t, double size, Widget child) => Container(
  width: size,
  height: size,
  alignment: Alignment.center,
  decoration: BoxDecoration(
    color: t.panel,
    border: Border.all(color: t.line),
  ),
  child: child,
);

Widget _audioHeader(
  BuildContext context,
  RaftTokens t, {
  required String filename,
  required double iconBoxSize,
  required double iconSize,
  required double gap,
  required double bottomPadding,
  required Color? subtitleColor,
  bool tooltipFilename = false,
  Widget? trailing,
}) {
  final title = Text(
    filename,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: _audioHeadingStyle(t, 14, 20, t.strong),
  );
  return Padding(
    padding: EdgeInsets.only(bottom: bottomPadding),
    child: Row(
      spacing: gap,
      children: [
        Container(
          width: iconBoxSize,
          height: iconBoxSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: t.colors['primary-soft'],
            border: Border.all(color: t.line),
          ),
          child: RaftIcon(RaftGlyph.music, size: iconSize, color: t.strong),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tooltipFilename
                  ? RaftTooltip(message: filename, child: title)
                  : title,
              Text(
                raftText(context, 'Audio file'),
                style: _audioHeadingStyle(t, 12, 16, subtitleColor),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class _AudioPlayer extends StatelessWidget {
  const _AudioPlayer({
    required this.filename,
    required this.playing,
    required this.position,
    required this.duration,
    required this.volume,
    this.onTogglePlay,
    this.onSeek,
    this.onVolume,
  });
  final String filename;
  final bool playing;
  final Duration position, duration;
  final double volume;
  final VoidCallback? onTogglePlay;
  final ValueChanged<Duration>? onSeek;
  final ValueChanged<double>? onVolume;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final known = duration > Duration.zero;
    final bounded = known && position > duration ? duration : position;
    final progress = known
        ? (bounded.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;
    final timeLabel =
        '${raftAudioTimestamp(bounded)} / ${raftAudioTimestamp(duration)}';
    final playLabel = raftFormat(
      context,
      playing ? 'Pause Audio {filename}' : 'Play Audio {filename}',
      {'filename': filename},
    );
    return Container(
      key: const Key('inline-audio-player'),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: t.colors['layer-inset'],
        border: Border.all(color: t.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Row(
            spacing: 8,
            children: [
              Semantics(
                button: true,
                label: playLabel,
                child: GestureDetector(
                  key: const Key('audio-play-toggle'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onTogglePlay,
                  child: _audioSquareBox(
                    t,
                    28,
                    RaftIcon(
                      playing ? RaftGlyph.pause : RaftGlyph.play,
                      size: 14,
                      color: t.strong,
                      filled: true,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _RailSlider(
                  key: const Key('audio-seek'),
                  semanticLabel: raftFormat(context, 'Seek audio {filename}', {
                    'filename': filename,
                  }),
                  semanticValue: timeLabel,
                  value: progress,
                  enabled: known,
                  height: 28,
                  rail: 8,
                  thumb: 12,
                  fill: t.colors['primary-strong']!,
                  onChanged: (v) => onSeek?.call(
                    Duration(
                      milliseconds: (v * duration.inMilliseconds).round(),
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 76),
                child: Text(
                  timeLabel,
                  key: const Key('audio-time'),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: t.monoFont,
                    fontSize: 11,
                    height: 16 / 11,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: t.muted,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 36),
            child: Row(
              spacing: 8,
              children: [
                RaftIcon(RaftGlyph.volume2, size: 13, color: t.muted),
                Expanded(
                  child: _RailSlider(
                    key: const Key('audio-volume'),
                    semanticLabel: raftFormat(
                      context,
                      'Audio volume {filename}',
                      {'filename': filename},
                    ),
                    semanticValue: '${(volume * 100).round()}%',
                    value: volume.clamp(0.0, 1.0),
                    enabled: true,
                    height: 24,
                    rail: 6,
                    thumb: 10,
                    fill: t.colors['primary-strong']!,
                    onChanged: (v) => onVolume?.call(v),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RailSlider extends StatelessWidget {
  const _RailSlider({
    super.key,
    required this.value,
    required this.enabled,
    required this.height,
    required this.rail,
    required this.thumb,
    required this.fill,
    required this.onChanged,
    required this.semanticLabel,
    required this.semanticValue,
  });
  final double value, height, rail, thumb;
  final bool enabled;
  final Color fill;
  final ValueChanged<double> onChanged;
  final String semanticLabel, semanticValue;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final boxBorder = BoxDecoration(
      color: t.panel,
      border: Border.all(color: t.line),
    );
    return Semantics(
      slider: true,
      label: semanticLabel,
      value: semanticValue,
      enabled: enabled,
      increasedValue: semanticValue,
      decreasedValue: semanticValue,
      onIncrease: enabled
          ? () => onChanged((value + .05).clamp(0.0, 1.0))
          : null,
      onDecrease: enabled
          ? () => onChanged((value - .05).clamp(0.0, 1.0))
          : null,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          void update(double dx) {
            if (!enabled || w <= 0) return;
            onChanged((dx / w).clamp(0.0, 1.0));
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => update(d.localPosition.dx),
            onHorizontalDragStart: (d) => update(d.localPosition.dx),
            onHorizontalDragUpdate: (d) => update(d.localPosition.dx),
            child: SizedBox(
              height: height,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: rail,
                    decoration: boxBorder,
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: value,
                      heightFactor: 1,
                      child: ColoredBox(color: fill),
                    ),
                  ),
                  Positioned(
                    left: w * value - thumb / 2,
                    child: Container(
                      width: thumb,
                      height: thumb,
                      decoration: boxBorder,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class RaftAttachmentStack extends StatelessWidget {
  const RaftAttachmentStack({
    super.key,
    this.gallery,
    this.videos = const [],
    this.audios = const [],
    this.others = const [],
  });
  final Widget? gallery;
  final List<Widget> videos, audios, others;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      ?gallery,
      if (videos.isNotEmpty)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: videos,
        ),
      if (audios.isNotEmpty)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: audios,
        ),
      if (others.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: others),
    ],
  );
}
