import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'design_primitives.dart' show RaftInteractive;
import 'icons.dart';
import 'preview_route.dart';
import 'raft/ui_tokens.dart';
import 'large_content_viewer.dart';
import 'localization.dart';
import 'text_scaling.dart';
import 'theme.dart';
import 'tokens/media_motion.g.dart';
import 'tokens/tokens.dart' show RaftTypeScale;
import 'video_controls.dart' show raftMediaChromeFade;
import 'window_chrome.dart';

abstract final class RaftPlatformKeys {
  static bool get apple =>
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.iOS;

  static SingleActivator command(LogicalKeyboardKey key) =>
      SingleActivator(key, meta: apple, control: !apple);
}

const raftMediaDismissDistance = 260.0;

const raftMediaDismissOffset = 120.0;
const raftMediaDismissVelocity = 700.0;

const raftMediaDismissScale = 0.82;

const raftMediaTopBarRow = 56.0;
const raftMediaChromeTarget = 44.0;

const raftMediaPhoneThumb = 44.0;
const raftMediaStripBand = 56.0;

const raftMediaDesktopThumb = 48.0;
const raftMediaDesktopStripBand = 48.0 + 16 + 8;

const raftMediaCaptionHeight = 62.0;

double _captionHeight(BuildContext context) => math.min(
  RaftScaled.extent(context, raftMediaCaptionHeight - 12, fontSize: 13) + 12,
  math.max(raftMediaCaptionHeight, MediaQuery.sizeOf(context).height / 3),
);

String raftMediaDuration(Duration value) {
  final seconds = value.inSeconds;
  final h = seconds ~/ 3600, m = seconds % 3600 ~/ 60, s = seconds % 60;
  String two(int n) => n.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '$m:${two(s)}';
}

class RaftMediaBrowserRoute<T> extends PageRoute<T>
    implements RaftPreviewRoute {
  RaftMediaBrowserRoute({
    required this.builder,
    this.reducedMotion = false,
    this.staged = false,
    super.settings,
  });
  final WidgetBuilder builder;

  final bool reducedMotion;

  final bool staged;

  bool _keepWindowChrome = false;

  @override
  void install() {
    _keepWindowChrome = RaftWindowChromeScope.hasHost(navigator!.context);
    super.install();
  }

  bool get stagedTransition => staged && !reducedMotion;

  static RaftMediaBrowserRoute<dynamic>? maybeOf(BuildContext context) {
    final route = ModalRoute.of(context);
    return route is RaftMediaBrowserRoute ? route : null;
  }

  CurvedAnimation? _scrim, _stage;

  Animation<double> get scrim => _scrim ??= CurvedAnimation(
    parent: animation!,
    curve: RaftMediaMotionTokens.openCurve,
    reverseCurve: RaftMediaMotionTokens.closeCurve.flipped,
  );

  Animation<double> get stage => _stage ??= CurvedAnimation(
    parent: animation!,
    curve: const Interval(0, RaftMediaMotionTokens.stageFadeUntil),
    reverseCurve: const Interval(1 - RaftMediaMotionTokens.stageFadeUntil, 1),
  );

  @override
  void dispose() {
    _scrim?.dispose();
    _stage?.dispose();
    super.dispose();
  }

  @override
  Duration get transitionDuration => reducedMotion
      ? RaftMediaMotionTokens.reducedDuration
      : RaftMediaMotionTokens.openDuration;

  @override
  Duration get reverseTransitionDuration => reducedMotion
      ? RaftMediaMotionTokens.reducedDuration
      : RaftMediaMotionTokens.closeDuration;

  @override
  bool get opaque => !_keepWindowChrome;

  @override
  bool get barrierDismissible => false;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  void setTranslucent(bool value) {
    final entries = overlayEntries;
    if (entries.isEmpty) return;
    entries.first.opaque =
        !_keepWindowChrome && !value && (animation?.isCompleted ?? false);
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => Semantics(
    scopesRoute: true,
    explicitChildNodes: true,
    child: RaftWindowChromePadding(
      child: Material(type: MaterialType.transparency, child: builder(context)),
    ),
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (stagedTransition) return child;
    return FadeTransition(
      opacity: reducedMotion ? animation : scrim,
      child: child,
    );
  }
}

class _StraightRectTween extends RectTween {
  _StraightRectTween({super.begin, super.end, this.live});
  final Rect? Function()? live;

  @override
  Rect? transform(double t) {
    final from = begin;
    final to = live?.call() ?? end;
    if (from == null || to == null) return super.transform(t);
    return Rect.fromLTRB(
      _lerp(from.left, to.left, t),
      _lerp(from.top, to.top, t),
      _lerp(from.right, to.right, t),
      _lerp(from.bottom, to.bottom, t),
    );
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}

class RaftMediaHero extends StatefulWidget {
  const RaftMediaHero({
    super.key,
    required this.tag,
    required this.child,
    this.image,
    this.radius = BorderRadius.zero,
    this.fit = BoxFit.cover,
    this.enabled = true,
  });
  final Object tag;
  final Widget child;

  final ImageProvider? image;

  final BorderRadius radius;

  final BoxFit fit;

  final bool enabled;

  @override
  State<RaftMediaHero> createState() => _RaftMediaHeroState();
}

class _RaftMediaHeroState extends State<RaftMediaHero> {
  ModalRoute<dynamic>? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
  }

  Rect? _liveBounds() {
    if (!mounted) return null;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    final rect = MatrixUtils.transformRect(
      box.getTransformTo(_route?.subtreeContext?.findRenderObject()),
      Offset.zero & box.size,
    );
    return rect.isFinite ? rect : null;
  }

  RectTween _rectTween(Rect? begin, Rect? end) =>
      _StraightRectTween(begin: begin, end: end, live: _liveBounds);

  Widget _shuttle(
    BuildContext flight,
    Animation<double> animation,
    HeroFlightDirection direction,
    BuildContext from,
    BuildContext to,
  ) {
    final push = direction == HeroFlightDirection.push;
    return _MediaHeroShuttle(
      image: widget.image!,
      animation: animation,
      card: push ? from : to,
      stage: push ? to : from,
    );
  }

  @override
  Widget build(BuildContext context) => HeroMode(
    enabled: widget.enabled,
    child: Hero(
      tag: widget.tag,
      createRectTween: _rectTween,
      curve: RaftMediaMotionTokens.openCurve,
      reverseCurve: RaftMediaMotionTokens.closeCurve.flipped,
      flightShuttleBuilder: widget.image == null ? null : _shuttle,
      child: widget.child,
    ),
  );
}

class _MediaHeroShuttle extends StatefulWidget {
  const _MediaHeroShuttle({
    required this.image,
    required this.animation,
    required this.card,
    required this.stage,
  });
  final ImageProvider image;
  final Animation<double> animation;

  final BuildContext card, stage;

  @override
  State<_MediaHeroShuttle> createState() => _MediaHeroShuttleState();
}

class _MediaHeroShuttleState extends State<_MediaHeroShuttle> {
  ImageStream? _stream;
  ImageStreamListener? _listener;
  Size? _bitmap;

  late final RaftMediaHero? _cardEnd = widget.card.mounted
      ? widget.card.findAncestorWidgetOfExactType<RaftMediaHero>()
      : null;
  late final RaftMediaHero? _stageEnd = widget.stage.mounted
      ? widget.stage.findAncestorWidgetOfExactType<RaftMediaHero>()
      : null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stream = widget.image.resolve(createLocalImageConfiguration(context));
    if (_stream?.key == stream.key) return;
    _unwatch();
    final listener = ImageStreamListener((info, synchronous) {
      final size = Size(
        info.image.width.toDouble(),
        info.image.height.toDouble(),
      );
      info.dispose();
      if (_bitmap == size) return;
      _bitmap = size;
      if (!synchronous && mounted) setState(() {});
    });
    stream.addListener(listener);
    _stream = stream;
    _listener = listener;
  }

  void _unwatch() {
    final listener = _listener;
    if (listener != null) _stream?.removeListener(listener);
    _stream = null;
    _listener = null;
  }

  @override
  void dispose() {
    _unwatch();
    super.dispose();
  }

  static double _scale(Size bitmap, Size box, BoxFit fit) {
    final w = box.width / bitmap.width, h = box.height / bitmap.height;
    return fit == BoxFit.contain || fit == BoxFit.scaleDown
        ? math.min(w, h)
        : math.max(w, h);
  }

  static Size? _visibleSize(BuildContext hero) {
    if (!hero.mounted) return null;
    final box = hero.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    final ancestor = Navigator.maybeOf(hero)?.context.findRenderObject();
    final rect = MatrixUtils.transformRect(
      box.getTransformTo(ancestor),
      Offset.zero & box.size,
    );
    return rect.isFinite ? rect.size : null;
  }

  Size? _cardBox, _stageBox;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.animation,
    builder: (context, _) {
      final t = widget.animation.value;
      _cardBox ??= _visibleSize(widget.card);
      _stageBox = _visibleSize(widget.stage) ?? _stageBox;
      final cardBox = _cardBox, stageBox = _stageBox, bitmap = _bitmap;
      final radius = _cardEnd?.radius ?? BorderRadius.zero;
      return ClipRRect(
        key: const ValueKey('media-hero-shuttle'),
        borderRadius: BorderRadius.lerp(radius, BorderRadius.zero, t)!,
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (bitmap == null ||
                bitmap.isEmpty ||
                cardBox == null ||
                stageBox == null) {
              return _picture(null, constraints.biggest);
            }
            final fromCard = _scale(
              bitmap,
              cardBox,
              _cardEnd?.fit ?? BoxFit.cover,
            );
            final toStage = _scale(
              bitmap,
              stageBox,
              _stageEnd?.fit ?? BoxFit.contain,
            );
            final scale = fromCard + (toStage - fromCard) * t;
            return _picture(
              Size(bitmap.width * scale, bitmap.height * scale),
              constraints.biggest,
            );
          },
        ),
      );
    },
  );

  Widget _picture(Size? size, Size clip) {
    // ignore: raft_lints/avoid_raw_image_decode -- The shuttle paints the host's already decoded card / stage bitmap.
    final image = Image(
      key: const ValueKey('media-hero-shuttle-picture'),
      image: widget.image,
      width: size?.width,
      height: size?.height,
      fit: size == null ? BoxFit.cover : BoxFit.fill,
      gaplessPlayback: true,
    );
    if (size == null) return image;
    return OverflowBox(
      minWidth: 0,
      minHeight: 0,
      maxWidth: size.width,
      maxHeight: size.height,
      child: image,
    );
  }
}

@immutable
class RaftMediaStripItem {
  const RaftMediaStripItem({
    required this.label,
    this.thumbnail,
    this.video = false,
    this.duration,
  });

  final String label;
  final ImageProvider? thumbnail;
  final bool video;
  final Duration? duration;
}

class RaftMediaStrip extends StatefulWidget {
  const RaftMediaStrip({
    super.key,
    required this.items,
    required this.index,
    required this.onSelect,
    this.compact = false,
  });
  final List<RaftMediaStripItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  final bool compact;

  @override
  State<RaftMediaStrip> createState() => _RaftMediaStripState();
}

class _RaftMediaStripState extends State<RaftMediaStrip> {
  static const _gap = 6.0;
  ScrollController? _scroll;
  double _viewport = 0;

  double get _thumb =>
      widget.compact ? raftMediaPhoneThumb : raftMediaDesktopThumb;

  double get _pad => widget.compact ? 6 : 8;
  double get _pitch => _thumb + _gap;
  double get _total => widget.items.length * _pitch - _gap;

  double _offsetFor(int i, double viewport) {
    final target = _pad + i * _pitch + _thumb / 2 - viewport / 2;
    final max = math.max(0.0, _total + 2 * _pad - viewport);
    return target.clamp(0.0, max);
  }

  @override
  void didUpdateWidget(RaftMediaStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) _reveal();
  }

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  void _reveal() {
    final reduce = MediaQuery.disableAnimationsOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final scroll = _scroll;
      if (!mounted || scroll == null || !scroll.hasClients) return;
      final offset = _offsetFor(widget.index, _viewport);
      if (reduce) {
        scroll.jumpTo(offset);
      } else {
        unawaited(
          scroll.animateTo(
            offset,
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
          ),
        );
      }
    });
  }

  void _wheel(PointerSignalEvent event) {
    final scroll = _scroll;
    if (event is! PointerScrollEvent || scroll == null || !scroll.hasClients) {
      return;
    }
    GestureBinding.instance.pointerSignalResolver.register(event, (e) {
      final delta = (e as PointerScrollEvent).scrollDelta;
      final position = scroll.position;
      scroll.jumpTo(
        (position.pixels + (delta.dx != 0 ? delta.dx : delta.dy)).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return RaftChrome(child: _strip(context, t));
  }

  Widget _strip(BuildContext context, RaftTokens t) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.only(bottom: widget.compact ? 0 : 16 - _pad),
        child: Listener(
          onPointerSignal: _wheel,
          child: SizedBox(
            key: const ValueKey('lightbox-thumbnails'),
            height: _thumb + 2 * _pad,
            child: LayoutBuilder(
              builder: (context, constraints) {
                _viewport = constraints.maxWidth;
                final scrolls = _total + 2 * _pad > _viewport;
                final side = scrolls ? _pad : (_viewport - _total) / 2;
                _scroll ??= ScrollController(
                  initialScrollOffset: _offsetFor(widget.index, _viewport),
                );
                final list = ListView.separated(
                  key: const ValueKey('lightbox-thumbnail-scroll'),
                  controller: _scroll,
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(
                    horizontal: side,
                    vertical: _pad,
                  ),
                  itemCount: widget.items.length,
                  separatorBuilder: (_, _) => const SizedBox(width: _gap),
                  itemBuilder: (context, i) => _thumbAt(context, t, i),
                );
                if (!scrolls) return list;
                return ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) => const LinearGradient(
                    colors: [
                      Color(0x00000000),
                      Color(0xFF000000),
                      Color(0xFF000000),
                      Color(0x00000000),
                    ],
                    stops: [0, .05, .95, 1],
                  ).createShader(r),
                  child: list,
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _thumbAt(BuildContext context, RaftTokens t, int i) {
    final item = widget.items[i];
    final active = i == widget.index;
    final sticker = !widget.compact;
    final onHud = t.ui['foreground-on-hud'];
    final border = active
        ? (t.colors[sticker ? 'selected' : 'accent-strong']!)
        : (sticker ? onHud : Colors.white).withValues(alpha: .3);
    final image = item.thumbnail;
    final thumb = _thumb;
    final stickerRadius = t.size('radius.sticker', fallback: 4);
    Widget box(Color edge) => Container(
      width: thumb,
      height: thumb,
      clipBehavior: sticker ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        borderRadius: sticker ? BorderRadius.circular(stickerRadius) : null,
        border: Border.all(color: edge, width: sticker ? 1.5 : 2),
        boxShadow: !active
            ? null
            : sticker
            ? [BoxShadow(color: t.colors['sticker-ink']!, spreadRadius: 1.5)]
            : t.themeShadows.sm.outer,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (image != null)
            // ignore: raft_lints/avoid_raw_image_decode -- Thumbnail strip reuses the already-decoded bitmaps of the message attachments (OneFrame bitmap providers, nothing left to resize).
            Image(image: image, fit: BoxFit.cover)
          else
            ColoredBox(
              color: (sticker ? onHud : Colors.white).withValues(alpha: .2),
              child: Center(
                child: Text(
                  '${i + 1}',
                  style: sticker
                      ? t.scale(
                          RaftTypeScale.monoMeta,
                          mono: true,
                          color: onHud.withValues(alpha: .7),
                        )
                      : TextStyle(
                          fontFamily: t.headingFont,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: .5),
                        ),
                ),
              ),
            ),
          if (item.video)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 15,
              child: ColoredBox(
                color: Colors.black.withValues(alpha: .62),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const RaftIcon(
                        RaftGlyph.play,
                        size: 8,
                        color: Colors.white,
                        filled: true,
                      ),
                      if (item.duration != null) ...[
                        const SizedBox(width: 4),
                        Text(
                          raftMediaDuration(item.duration!),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            height: 1,
                            fontWeight: FontWeight.w700,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    return RaftInteractive(
      key: ValueKey('lightbox-thumbnail-$i'),
      onPressed: () => widget.onSelect(i),
      semanticLabel: item.label,
      selected: active,
      builder: (_, state) {
        final lift = sticker && !active && state.hovered;
        final shown = box(lift ? onHud.withValues(alpha: .6) : border);
        return ExcludeSemantics(
          child: active
              ? shown
              : Opacity(
                  opacity: lift ? 1 : (widget.compact ? .72 : .6),
                  child: shown,
                ),
        );
      },
    );
  }
}

@immutable
class RaftMediaAction {
  const RaftMediaAction({
    required this.glyph,
    required this.label,
    required this.onPressed,
    this.id,
  });
  final RaftGlyph glyph;
  final String label;
  final ValueChanged<Rect> onPressed;
  final Key? id;
}

class RaftMediaChromeButton extends StatelessWidget {
  const RaftMediaChromeButton({
    super.key,
    required this.glyph,
    required this.label,
    required this.onPressed,
  });
  final RaftGlyph glyph;
  final String label;
  final ValueChanged<Rect> onPressed;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    void press() {
      final box = context.findRenderObject();
      onPressed(
        box is RenderBox && box.hasSize
            ? box.localToGlobal(Offset.zero) & box.size
            : Rect.zero,
      );
    }

    return RaftChrome(
      child: RaftLargeContentViewer(
        label: label,
        onActivate: press,
        iconBuilder: (context, size) =>
            RaftIcon(glyph, size: size, color: IconTheme.of(context).color),
        child: _button(t, press),
      ),
    );
  }

  Widget _button(RaftTokens t, VoidCallback press) {
    return RaftInteractive(
      semanticLabel: label,
      onPressed: press,
      builder: (_, state) => SizedBox.square(
        dimension: raftMediaChromeTarget,
        child: Center(
          child: Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: state.pressed ? .62 : .42),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: .16)),
            ),
            child: RaftIcon(glyph, size: 18, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class RaftMediaDismissible extends StatefulWidget {
  const RaftMediaDismissible({
    super.key,
    required this.enabled,
    required this.onDismiss,
    required this.progress,
    required this.child,
    this.onDragChanged,
  });
  final bool enabled;
  final VoidCallback onDismiss;
  final ValueNotifier<double> progress;

  final ValueChanged<bool>? onDragChanged;
  final Widget child;

  @override
  State<RaftMediaDismissible> createState() => _RaftMediaDismissibleState();
}

class _RaftMediaDismissibleState extends State<RaftMediaDismissible>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  );
  double _dy = 0;

  int _pointers = 0;

  double _from = 0;

  @override
  void initState() {
    super.initState();
    _spring.addListener(
      () => _set(_from * (1 - Curves.easeOut.transform(_spring.value))),
    );
  }

  void _set(double value) {
    _dy = value;
    widget.progress.value = (value / raftMediaDismissDistance).clamp(0.0, 1.0);
  }

  @override
  void dispose() {
    _spring.dispose();
    super.dispose();
  }

  void _start(DragStartDetails _) {
    _spring.stop();
    widget.onDragChanged?.call(true);
    RaftMediaBrowserRoute.maybeOf(context)?.setTranslucent(true);
  }

  void _update(DragUpdateDetails details) {
    if (_pointers > 1) return;
    _set(math.max(0, _dy + details.delta.dy));
  }

  void _end(DragEndDetails details) {
    if (_pointers <= 1 &&
        (_dy > raftMediaDismissOffset ||
            details.velocity.pixelsPerSecond.dy > raftMediaDismissVelocity)) {
      widget.onDismiss();
      return;
    }
    _release();
  }

  void _release() {
    _from = _dy;
    unawaited(
      _spring.forward(from: 0).whenComplete(() {
        if (!mounted) return;
        _set(0);
        widget.onDragChanged?.call(false);
        RaftMediaBrowserRoute.maybeOf(context)?.setTranslucent(false);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _pointers++,
      onPointerUp: (_) => _pointers = math.max(0, _pointers - 1),
      onPointerCancel: (_) => _pointers = math.max(0, _pointers - 1),
      child: RawGestureDetector(
        key: const ValueKey('media-dismiss'),
        behavior: HitTestBehavior.translucent,
        gestures: {
          if (widget.enabled)
            VerticalDragGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  VerticalDragGestureRecognizer
                >(
                  () => VerticalDragGestureRecognizer(
                    supportedDevices: const {PointerDeviceKind.touch},
                  ),
                  (recognizer) => recognizer
                    ..onStart = _start
                    ..onUpdate = _update
                    ..onEnd = _end
                    ..onCancel = _release,
                ),
        },
        child: ValueListenableBuilder<double>(
          valueListenable: widget.progress,
          builder: (context, progress, child) => Transform.translate(
            offset: Offset(0, _dy),
            child: Transform.scale(
              scale: reduced ? 1 : 1 - (1 - raftMediaDismissScale) * progress,
              child: child,
            ),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class RaftMediaImmersiveShell extends StatefulWidget {
  const RaftMediaImmersiveShell({
    super.key,
    required this.title,
    required this.chrome,
    required this.onClose,
    required this.child,
    this.subtitle,
    this.counter,
    this.actions = const [],
    this.strip,
    this.caption,
    this.shortcuts = const {},
    this.dismissEnabled = true,
    this.onDismissDrag,
    this.backLabel = 'Back',
  });
  final String title;
  final String? subtitle;

  final ValueListenable<bool> chrome;
  final VoidCallback onClose;
  final Widget? counter;
  final List<RaftMediaAction> actions;
  final Widget? strip;
  final String? caption;
  final Map<ShortcutActivator, VoidCallback> shortcuts;

  final bool dismissEnabled;

  final ValueChanged<bool>? onDismissDrag;
  final String backLabel;
  final Widget child;

  @override
  State<RaftMediaImmersiveShell> createState() =>
      _RaftMediaImmersiveShellState();
}

class _RaftMediaImmersiveShellState extends State<RaftMediaImmersiveShell> {
  final progress = ValueNotifier<double>(0);

  late final phase = ValueNotifier<_Flight>(_Flight.settled);

  RaftMediaBrowserRoute<dynamic>? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final found = RaftMediaBrowserRoute.maybeOf(context);
    final next = found?.stagedTransition == true ? found : null;
    if (!identical(next, _route)) {
      _unwatchRoute();
      _route = next;
      next?.animation?.addListener(_syncPhase);
      next?.animation?.addStatusListener(_syncPhaseStatus);
    }
    _syncPhase();
  }

  void _unwatchRoute() {
    _route?.animation?.removeListener(_syncPhase);
    _route?.animation?.removeStatusListener(_syncPhaseStatus);
  }

  void _syncPhaseStatus(AnimationStatus _) => _syncPhase();

  void _syncPhase() {
    final animation = _route?.animation;
    phase.value = animation == null
        ? _Flight.settled
        : _route!.offstage
        ? _Flight.entering
        : switch (animation.status) {
            AnimationStatus.reverse => _Flight.leaving,
            AnimationStatus.completed => _Flight.settled,
            AnimationStatus.forward =>
              animation.value >= RaftMediaMotionTokens.chromeRevealAt
                  ? _Flight.settled
                  : _Flight.entering,
            AnimationStatus.dismissed => _Flight.entering,
          };
  }

  double? _barExtent, _contentExtent;

  void _measured({double? bar, double? content}) {
    if ((bar == null || bar == _barExtent) &&
        (content == null || content == _contentExtent)) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _barExtent = bar ?? _barExtent;
        _contentExtent = content ?? _contentExtent;
      });
    });
  }

  @override
  void dispose() {
    _unwatchRoute();
    progress.dispose();
    phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final landscape = media.orientation == Orientation.landscape;
    final safe = media.padding;
    final topBar = raftMediaTopBarRow + safe.top;
    final hasStrip = widget.strip != null && !landscape;
    final hasCaption = widget.caption != null && !landscape;
    final bottomBand = hasCaption || hasStrip
        ? safe.bottom +
              8 +
              (hasCaption ? _captionHeight(context) : 0) +
              (hasStrip ? raftMediaStripBand : 0)
        : safe.bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarBrightness: Brightness.dark,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarContrastEnforced: false,
      ),
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): widget.onClose,
          ...widget.shortcuts,
        },
        child: Focus(
          autofocus: true,
          child: _stack(
            context,
            safe: safe,
            topBar: topBar,
            bottomBand: bottomBand,
            hasStrip: hasStrip,
            hasCaption: hasCaption,
          ),
        ),
      ),
    );
  }

  Widget _stack(
    BuildContext context, {
    required EdgeInsets safe,
    required double topBar,
    required double bottomBand,
    required bool hasStrip,
    required bool hasCaption,
  }) {
    final t = RaftTokens.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final alwaysShown = MediaQuery.accessibleNavigationOf(context);
    Widget layer(Widget Function(BuildContext) build) => _ChromeBuilder(
      chrome: widget.chrome,
      drag: progress,
      phase: phase,
      builder: (context, shown, drag, flight) {
        final visible = (shown || alwaysShown) && flight == _Flight.settled;
        final fade = reduced
            ? Duration.zero
            : flight == _Flight.leaving
            ? RaftMediaMotionTokens.chromeFadeOut
            : raftMediaChromeFade;
        final dragFade = 1 - (drag * raftMediaDismissDistance / 40).clamp(0, 1);
        return IgnorePointer(
          ignoring: !visible,
          child: AnimatedOpacity(
            duration: fade,
            opacity: visible ? dragFade.toDouble() : 0,
            child: ExcludeSemantics(excluding: !visible, child: build(context)),
          ),
        );
      },
    );

    final top = layer((context) {
      final grows = RaftScaled.grows(context);
      final barHeight = topBar + (0);
      final row = Container(
        height: grows ? null : barHeight,
        constraints: grows ? BoxConstraints(minHeight: barHeight) : null,
        padding: EdgeInsets.fromLTRB(
          4 + safe.left,
          safe.top,
          4 + safe.right,
          0,
        ),
        child: Row(
          children: [
            RaftMediaChromeButton(
              glyph: RaftGlyph.chevronLeft,
              label: raftText(context, widget.backLabel),
              onPressed: (_) => widget.onClose(),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    maxLines: grows ? null : 1,
                    overflow: grows ? TextOverflow.clip : TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: t.headingFont,
                      fontSize: 15,
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  if (widget.subtitle != null)
                    Text(
                      widget.subtitle!,
                      maxLines: grows ? null : 1,
                      overflow: grows
                          ? TextOverflow.clip
                          : TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: t.bodyFont,
                        fontSize: 12,
                        height: 1.35,
                        color: Colors.white.withValues(alpha: .78),
                      ),
                    ),
                ],
              ),
            ),
            if (widget.counter != null) ...[
              const SizedBox(width: 6),
              widget.counter!,
            ],
            for (final action in widget.actions)
              RaftMediaChromeButton(
                key: action.id,
                glyph: action.glyph,
                label: raftText(context, action.label),
                onPressed: action.onPressed,
              ),
          ],
        ),
      );
      final bar = Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: .8),
                      Colors.black.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          row,
        ],
      );
      return _ReportSize(
        onSize: (size) => _measured(bar: size.height),
        child: RaftChrome(child: RaftLargeContentScope(child: bar)),
      );
    });

    final bottom = layer((context) {
      final content = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasCaption) _MediaCaption(text: widget.caption!),
          if (hasStrip)
            SizedBox(height: raftMediaStripBand, child: widget.strip!),
        ],
      );
      return Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0),
                      Colors.black.withValues(alpha: .78),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              safe.left,
              12,
              safe.right,
              safe.bottom + 8,
            ),
            child: _ReportSize(
              onSize: (size) => _measured(content: size.height),
              child: content,
            ),
          ),
        ],
      );
    });

    final scrim = _route?.scrim;
    final stageFade = _route?.stage;
    Widget stage(Widget child) => stageFade == null
        ? child
        : FadeTransition(opacity: stageFade, child: child);
    return Stack(
      fit: StackFit.expand,
      children: [
        ValueListenableBuilder<double>(
          valueListenable: progress,
          builder: (_, drag, _) => scrim == null
              ? ColoredBox(
                  key: const ValueKey('media-scrim'),
                  color: Colors.black.withValues(alpha: 1 - drag),
                )
              : AnimatedBuilder(
                  animation: scrim,
                  builder: (_, _) => ColoredBox(
                    key: const ValueKey('media-scrim'),
                    color: Colors.black.withValues(
                      alpha: (1 - drag) * scrim.value,
                    ),
                  ),
                ),
        ),
        Positioned.fill(
          child: stage(
            RaftMediaDismissible(
              enabled: widget.dismissEnabled,
              progress: progress,
              onDismiss: widget.onClose,
              onDragChanged: widget.onDismissDrag,
              child: ValueListenableBuilder<bool>(
                valueListenable: widget.chrome,
                builder: (context, shown, child) {
                  final visible = shown || alwaysShown;
                  final bar = _barExtent ?? topBar;
                  final band = _contentExtent == null
                      ? bottomBand
                      : (hasCaption || hasStrip)
                      ? safe.bottom + 8 + _contentExtent!
                      : safe.bottom;
                  return RaftMediaChromeInsets(
                    visible: visible,
                    top: visible ? bar : safe.top,
                    bottom: visible ? band : safe.bottom,
                    child: child!,
                  );
                },
                child: widget.child,
              ),
            ),
          ),
        ),
        Positioned(left: 0, right: 0, top: 0, child: top),
        Positioned(left: 0, right: 0, bottom: 0, child: bottom),
      ],
    );
  }
}

class _ReportSize extends StatefulWidget {
  const _ReportSize({required this.onSize, required this.child});
  final ValueChanged<Size> onSize;
  final Widget child;
  @override
  State<_ReportSize> createState() => _ReportSizeState();
}

class _ReportSizeState extends State<_ReportSize> {
  Size? _last;

  void _report() {
    if (!mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size == _last) return;
    _last = box.size;
    widget.onSize(box.size);
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _report());
    return NotificationListener<SizeChangedLayoutNotification>(
      onNotification: (_) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _report());
        return false;
      },
      child: SizeChangedLayoutNotifier(child: widget.child),
    );
  }
}

class RaftMediaChromeInsets extends InheritedWidget {
  const RaftMediaChromeInsets({
    super.key,
    required this.top,
    required this.bottom,
    required this.visible,
    required super.child,
  });
  final double top, bottom;

  final bool visible;

  EdgeInsets get imageRoom => EdgeInsets.only(top: top, bottom: bottom);

  static RaftMediaChromeInsets? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RaftMediaChromeInsets>();

  @override
  bool updateShouldNotify(RaftMediaChromeInsets old) =>
      top != old.top || bottom != old.bottom || visible != old.visible;
}

enum _Flight { entering, settled, leaving }

class _ChromeBuilder extends StatelessWidget {
  const _ChromeBuilder({
    required this.chrome,
    required this.drag,
    required this.phase,
    required this.builder,
  });
  final ValueListenable<bool> chrome;
  final ValueListenable<double> drag;
  final ValueListenable<_Flight> phase;
  final Widget Function(BuildContext, bool, double, _Flight) builder;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([chrome, drag, phase]),
    builder: (context, _) =>
        builder(context, chrome.value, drag.value, phase.value),
  );
}

class _MediaCaption extends StatefulWidget {
  const _MediaCaption({required this.text});
  final String text;
  @override
  State<_MediaCaption> createState() => _MediaCaptionState();
}

class _MediaCaptionState extends State<_MediaCaption> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Semantics(
      container: true,
      label: widget.text,
      child: GestureDetector(
        key: const ValueKey('media-caption'),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => expanded = !expanded),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: SizedBox(
            height: expanded ? null : _captionHeight(context) - 12,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: expanded ? 200 : _captionHeight(context) - 12,
              ),
              child: SingleChildScrollView(
                physics: expanded
                    ? const ClampingScrollPhysics()
                    : const NeverScrollableScrollPhysics(),
                child: Text(
                  widget.text,
                  maxLines: expanded ? null : 2,
                  overflow: expanded
                      ? TextOverflow.clip
                      : TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: t.bodyFont,
                    fontSize: 13,
                    height: 1.35,
                    color: Colors.white.withValues(alpha: .92),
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
