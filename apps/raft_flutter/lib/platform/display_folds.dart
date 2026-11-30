import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

const kRaftEngineReportsIosFolds = false;
const _hinges = {'none', 'unknown', 'closed', 'partiallyOpen', 'fullyOpen'};
const _kinds = {'division', 'occlusion'};

@immutable
class FoldSnapshot {
  const FoldSnapshot({
    required this.hinge,
    required this.regions,
    required this.viewSize,
  });

  final String hinge;
  final List<({String kind, bool active, Rect bounds})> regions;
  final Size viewSize;

  static FoldSnapshot? parse(Object? payload) {
    if (payload is! Map) return null;
    double? n(Object? v) => v is num && v.isFinite ? v.toDouble() : null;
    final w = n(payload['viewWidth']), h = n(payload['viewHeight']);
    final hinge = payload['hinge'], raw = payload['regions'];
    if (w == null ||
        h == null ||
        w <= 0 ||
        h <= 0 ||
        !_hinges.contains(hinge) ||
        raw is! List) {
      return null;
    }
    final regions = <({String kind, bool active, Rect bounds})>[];
    for (final r in raw) {
      if (r is! Map) return null;
      final x = n(r['x']), y = n(r['y']), rw = n(r['w']), rh = n(r['h']);
      final k = r['kind'], a = r['active'];
      if (x == null ||
          y == null ||
          rw == null ||
          rh == null ||
          !_kinds.contains(k) ||
          a is! bool) {
        return null;
      }
      regions.add((
        kind: k as String,
        active: a,
        bounds: Rect.fromLTWH(x, y, rw, rh),
      ));
    }
    return FoldSnapshot(
      hinge: hinge as String,
      regions: List.unmodifiable(regions),
      viewSize: Size(w, h),
    );
  }
}

List<DisplayFeature> raftFoldFeatures(FoldSnapshot snapshot) {
  if (snapshot.hinge == 'closed' || snapshot.hinge == 'none') return const [];
  final view = Offset.zero & snapshot.viewSize;
  final out = <DisplayFeature>[];
  for (final r in snapshot.regions) {
    final div = r.kind == 'division';
    if (!r.active || r.bounds.isEmpty) continue;
    if (r.kind != 'occlusion' && !(div && snapshot.hinge == 'partiallyOpen')) {
      continue;
    }
    final b = r.bounds.intersect(view);
    if (!b.isEmpty) {
      out.add(
        DisplayFeature(
          bounds: b,
          type: div ? DisplayFeatureType.fold : DisplayFeatureType.cutout,
          state: div
              ? DisplayFeatureState.postureHalfOpened
              : DisplayFeatureState.unknown,
        ),
      );
    }
  }
  return out;
}

Stream<Object?> _nativeFoldEvents() {
  const ch = EventChannel('app.raft/display-folds');
  final m = MethodChannel(ch.name, ch.codec, ch.binaryMessenger);
  late StreamController<Object?> ev;
  ev = StreamController<Object?>(
    onListen: () async {
      ch.binaryMessenger.setMessageHandler(ch.name, (msg) async {
        if (msg == null) {
          await ev.close();
        } else {
          try {
            ev.add(ch.codec.decodeEnvelope(msg));
          } catch (e, st) {
            ev.addError(e, st);
          }
        }
        return null;
      });
      try {
        await m.invokeMethod<void>('listen');
      } catch (e, st) {
        if (!ev.isClosed) ev.addError(e, st);
      }
    },
    onCancel: () async {
      ch.binaryMessenger.setMessageHandler(ch.name, null);
      try {
        await m.invokeMethod<void>('cancel');
      } catch (_) {}
    },
  );
  return ev.stream;
}

class RaftNativeDisplayFeatures extends StatefulWidget {
  const RaftNativeDisplayFeatures({
    super.key,
    required this.child,
    this.snapshots,
    this.engineReportsIosFolds = kRaftEngineReportsIosFolds,
  });

  final Widget child;
  final Stream<FoldSnapshot>? snapshots;
  final bool engineReportsIosFolds;

  @override
  State<RaftNativeDisplayFeatures> createState() => _FoldState();
}

class _FoldState extends State<RaftNativeDisplayFeatures> {
  StreamSubscription<Object?>? _sub;
  FoldSnapshot? _snap;
  List<DisplayFeature> _feats = const [];
  // ignore: raft_lints/avoid_imperative_notice_state -- Suppresses duplicate debug logs; no user-visible notice state.
  bool _logged = false;

  bool get _owns =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.iOS &&
      !widget.engineReportsIosFolds;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() {
    if (!_owns) return;
    final Stream<Object?> s = widget.snapshots ?? _nativeFoldEvents();
    _sub = s.listen((e) {
      final snap = e is FoldSnapshot ? e : FoldSnapshot.parse(e);
      if (snap == null) {
        _fail('Invalid display-fold snapshot');
      } else {
        setState(() => _snap = snap);
      }
    }, onError: (Object e) => _fail(e));
  }

  void _fail(Object e) {
    if (!_logged) {
      _logged = true;
      debugPrint('Display folds unavailable: $e');
    }
    setState(() => _snap = null);
  }

  @override
  void didUpdateWidget(RaftNativeDisplayFeatures old) {
    super.didUpdateWidget(old);
    if (old.snapshots != widget.snapshots ||
        old.engineReportsIosFolds != widget.engineReportsIosFolds) {
      _sub?.cancel();
      _snap = null;
      _subscribe();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_owns) return widget.child;
    final mq = MediaQuery.of(context);
    final s = _snap, sz = mq.size;
    final next = <DisplayFeature>[
      if (s != null &&
          (s.viewSize.width - sz.width).abs() <= 1 &&
          (s.viewSize.height - sz.height).abs() <= 1)
        for (final f in raftFoldFeatures(s))
          DisplayFeature(
            bounds: Rect.fromLTRB(
              f.bounds.left,
              f.bounds.top,
              f.bounds.right == s.viewSize.width ? sz.width : f.bounds.right,
              f.bounds.bottom == s.viewSize.height
                  ? sz.height
                  : f.bounds.bottom,
            ),
            type: f.type,
            state: f.state,
          ),
    ];
    if (!listEquals(_feats, next)) _feats = List.unmodifiable(next);
    var child = widget.child;
    if (!kReleaseMode && const bool.fromEnvironment('RAFT_FOLD_DEBUG')) {
      child = Stack(
        fit: StackFit.passthrough,
        children: [
          child,
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _FoldPainter(_feats)),
            ),
          ),
        ],
      );
    }
    return MediaQuery(
      data: mq.copyWith(displayFeatures: _feats),
      child: child,
    );
  }
}

class _FoldPainter extends CustomPainter {
  _FoldPainter(this.features);
  final List<DisplayFeature> features;

  @override
  void paint(Canvas canvas, Size size) {
    // ds-allow: diagnostic feature rectangles, debug/profile builds only.
    final p = Paint()..color = const Color(0x66FF0066);
    for (final f in features) {
      canvas.drawRect(f.bounds, p);
    }
  }

  @override
  bool shouldRepaint(_FoldPainter old) => !identical(features, old.features);
}
