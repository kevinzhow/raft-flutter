import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

typedef ImeVisibility = Future<bool?> Function();

const keyboardInsetSettleDelay = Duration(milliseconds: 250);
const _ch = MethodChannel('app.raft/ime');

Future<bool?> nativeImeVisible() async {
  try {
    return await _ch.invokeMethod<bool>('visible');
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}

class KeyboardInsetGuard extends StatefulWidget {
  const KeyboardInsetGuard({super.key, this.imeVisible, required this.child});
  final ImeVisibility? imeVisible;
  final Widget child;
  @override
  State<KeyboardInsetGuard> createState() => _GuardState();
}

class _GuardState extends State<KeyboardInsetGuard>
    with WidgetsBindingObserver {
  double? _stale;
  int _seq = 0;
  Timer? _t;

  double get _raw => View.of(context).viewInsets.bottom;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addListener(_clear);
  }

  @override
  void dispose() {
    _t?.cancel();
    FocusManager.instance.removeListener(_clear);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_reconcile());
  }

  @override
  void didChangeMetrics() {
    if (_stale != null && _raw != _stale) _clear();
    _t?.cancel();
    if (_stale == null && _raw > 0 && widget.imeVisible != null) {
      _t = Timer(keyboardInsetSettleDelay, () => unawaited(_reconcile()));
    }
  }

  void _clear() {
    if (_stale != null) setState(() => _stale = null);
  }

  Future<void> _reconcile() async {
    final probe = widget.imeVisible, raw = _raw;
    if (probe == null || raw <= 0) return;
    final seq = ++_seq;
    if (await probe() == false && mounted && seq == _seq && _raw == raw) {
      setState(() => _stale = raw);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (_stale == null || _raw != _stale) return widget.child;
    return MediaQuery(
      data: mq.copyWith(
        viewInsets: mq.viewInsets.copyWith(bottom: 0),
        padding: mq.padding.copyWith(bottom: mq.viewPadding.bottom),
      ),
      child: widget.child,
    );
  }
}

ImeVisibility? get platformImeVisibility =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android
    ? nativeImeVisible
    : null;
