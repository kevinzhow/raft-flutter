import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

const _appleSizes = <int, List<int>>{
  11: [11, 11, 11, 11, 12, 14, 15, 19, 23, 27, 32, 37],
  12: [11, 11, 11, 12, 14, 15, 17, 21, 25, 30, 35, 40],
  13: [12, 12, 12, 13, 15, 17, 19, 23, 27, 33, 38, 44],
  15: [12, 13, 14, 15, 17, 19, 21, 25, 30, 36, 42, 49],
  16: [13, 14, 15, 16, 18, 20, 22, 26, 32, 38, 44, 51],
  17: [14, 15, 16, 17, 19, 21, 23, 28, 33, 40, 47, 53],
  20: [17, 18, 19, 20, 22, 24, 26, 31, 37, 43, 49, 55],
  22: [19, 20, 21, 22, 24, 26, 28, 34, 39, 44, 50, 56],
  28: [25, 26, 27, 28, 30, 32, 34, 38, 43, 48, 53, 58],
  34: [31, 32, 33, 34, 36, 38, 40, 44, 48, 52, 56, 60],
};

final _bodyFactors = [for (final s in _appleSizes[17]!) s / 17];
final _anchors = _appleSizes.keys.toList();

const _firstAccessibilityCategory = 7;

@immutable
final class RaftTextScaler extends TextScaler {
  RaftTextScaler(this.platform) : _linearFactor = _linearFactorOf(platform);

  final TextScaler platform;

  final double? _linearFactor;

  bool get appliesCurve => _linearFactor != null;

  static double? _linearFactorOf(TextScaler s) {
    final small = s.scale(10) / 10;
    final large = s.scale(34) / 34;
    if ((small - large).abs() > 1e-3) return null;
    return s.scale(17) / 17;
  }

  static double scaleLinearFactor(double factor, double fontSize) {
    if (factor <= 1.0 || fontSize <= 0) return fontSize * factor;
    final overshoot = factor > _bodyFactors.last
        ? factor / _bodyFactors.last
        : 1.0;
    return _scaled(fontSize, _category(factor)) * overshoot;
  }

  static double _category(double factor) {
    final last = _bodyFactors.length - 1;
    if (factor >= _bodyFactors[last]) return last.toDouble();
    for (var i = 0; i < last; i++) {
      final a = _bodyFactors[i], b = _bodyFactors[i + 1];
      if (factor <= b) {
        return i + (factor - a) / (b - a);
      }
    }
    return last.toDouble();
  }

  static double _anchorSize(int anchor, double category) {
    final row = _appleSizes[anchor]!;
    final i = category.floor().clamp(0, row.length - 1);
    final j = math.min(i + 1, row.length - 1);
    return row[i] + (row[j] - row[i]) * (category - i);
  }

  static double _scaled(double fontSize, double category) {
    final first = _anchors.first, last = _anchors.last;
    if (fontSize <= first) {
      return fontSize * _anchorSize(first, category) / first;
    }
    if (fontSize >= last) {
      return fontSize * _anchorSize(last, category) / last;
    }
    for (var i = 0; i < _anchors.length - 1; i++) {
      final a = _anchors[i], b = _anchors[i + 1];
      if (fontSize <= b) {
        final t = (fontSize - a) / (b - a);
        final sa = _anchorSize(a, category), sb = _anchorSize(b, category);
        return sa + (sb - sa) * t;
      }
    }
    return fontSize;
  }

  @override
  double scale(double fontSize) {
    final factor = _linearFactor;
    if (factor == null) return platform.scale(fontSize);
    return scaleLinearFactor(factor, fontSize);
  }

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => scale(17) / 17;

  @override
  bool operator ==(Object other) =>
      other is RaftTextScaler && other.platform == platform;

  @override
  int get hashCode => Object.hash(RaftTextScaler, platform);

  @override
  String toString() => 'RaftTextScaler($platform)';
}

bool raftIsAccessibilityTextSize(TextScaler content) {
  final s = content is RaftTextScaler ? content : RaftTextScaler(content);
  final f = s._linearFactor ?? (s.platform.scale(17) / 17);
  return f >= _bodyFactors[_firstAccessibilityCategory] - 1e-6;
}

class RaftTextScaling extends StatefulWidget {
  const RaftTextScaling({super.key, required this.child});

  final Widget child;

  static const double chromeMaxScale = 1.35;

  static TextScaler contentOf(BuildContext context) =>
      MediaQuery.textScalerOf(context);

  @override
  State<RaftTextScaling> createState() => _RaftTextScalingState();
}

class _RaftTextScalingState extends State<RaftTextScaling> {
  List<ui.DisplayFeature>? _features;

  List<ui.DisplayFeature> _stable(List<ui.DisplayFeature> next) {
    final previous = _features;
    if (previous != null && listEquals(previous, next)) return previous;
    return _features = next;
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final platform = media.textScaler;
    final content = platform is RaftTextScaler
        ? platform
        : RaftTextScaler(platform);
    return MediaQuery(
      data: media.copyWith(
        textScaler: content,
        displayFeatures: _stable(media.displayFeatures),
      ),
      child: widget.child,
    );
  }
}

class RaftChrome extends StatelessWidget {
  const RaftChrome({super.key, required this.child});

  final Widget child;

  static const _probeSizes = [11.0, 13.0, 17.0];

  static bool _hides(TextScaler content, TextScaler bounded) {
    for (final size in _probeSizes) {
      if (content.scale(size) > bounded.scale(size) + 1e-6) return true;
    }
    return false;
  }

  static TextScaler contentScalerOf(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_RaftChromeScope>();
    return scope?.content ?? MediaQuery.textScalerOf(context);
  }

  static TextScaler boundedScalerOf(BuildContext context) =>
      contentScalerOf(context)
          .clamp(maxScaleFactor: RaftTextScaling.chromeMaxScale);

  static bool engagedOf(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_RaftChromeScope>();
    return scope?.engaged ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final outer = context.getInheritedWidgetOfExactType<_RaftChromeScope>();
    final content = outer?.content ?? MediaQuery.textScalerOf(context);
    final bounded = content.clamp(
      maxScaleFactor: RaftTextScaling.chromeMaxScale,
    );
    if (!_hides(content, bounded)) return child;
    return _RaftChromeScope(
      content: content,
      engaged: true,
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: bounded),
        child: child,
      ),
    );
  }
}

class _RaftChromeScope extends InheritedWidget {
  const _RaftChromeScope({
    required this.content,
    required this.engaged,
    required super.child,
  });

  final TextScaler content;
  final bool engaged;

  @override
  bool updateShouldNotify(_RaftChromeScope old) =>
      old.content != content || old.engaged != engaged;
}

abstract final class RaftScaled {
  static bool grows(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(14) > 14.0 + 1e-6;

  static Widget lineBox(
    BuildContext context, {
    required double height,
    required Widget child,
  }) => grows(context)
      ? ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: child,
        )
      : SizedBox(height: height, child: child);

  static double extent(
    BuildContext context,
    double px, {
    double fontSize = 14,
  }) {
    final scaled = MediaQuery.textScalerOf(context).scale(fontSize);
    return scaled <= fontSize ? px : px * scaled / fontSize;
  }
}
