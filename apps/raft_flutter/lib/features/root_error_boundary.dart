import 'dart:async';
import 'dart:io' show HttpException, SocketException;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show MissingPluginException, PlatformException;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/device_preferences.dart';
import '../platform/display_folds.dart';
import '../data/user_error.dart' show redactErrorText;

@immutable
class RootErrorReport {
  const RootErrorReport({
    required this.message,
    this.stack,
    this.componentStack,
  });
  final String message;
  final String? stack;
  final String? componentStack;

  String get details {
    final text = message.trim();
    final trace = stack?.trim() ?? '';
    return redactErrorText(
      [if (text.isNotEmpty) text, if (trace.isNotEmpty) trace].join('\n\n'),
    );
  }
}

bool rootErrorIsFatal(
  Object error, {
  String? library,
  String? context,
  StackTrace? stack,
}) {
  if (stack != null && _selectionSortFailure(stack)) return false;
  if (semanticsFlushFailure(error, stack)) return false;
  if (error is RaftApiException ||
      error is SocketException ||
      error is HttpException ||
      error is TimeoutException ||
      error is PlatformException ||
      error is MissingPluginException ||
      error is FormatException && library == 'image resource service') {
    return false;
  }
  if (library == 'image resource service' ||
      library == 'gesture library' ||
      library == 'services library') {
    return false;
  }
  final description = context?.toLowerCase() ?? '';
  if (description.contains('gesture') || description.contains('dispatching')) {
    return false;
  }
  return true;
}

bool _selectionSortFailure(StackTrace stack) {
  final trace = stack.toString();
  return trace.contains('selectable_region.dart') &&
      (trace.contains('_flushAdditions') ||
          trace.contains('_compareScreenOrder'));
}

bool semanticsFlushFailure(Object error, StackTrace? stack) {
  if (error is! TypeError || stack == null) return false;
  if (!error.toString().contains('Null check operator used on a null value')) {
    return false;
  }
  final frames = stack
      .toString()
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  return frames.isNotEmpty &&
      frames.first.contains('_RenderObjectSemantics.') &&
      frames.first.contains('rendering/object.dart') &&
      frames.any((line) => line.contains('PipelineOwner.flushSemantics'));
}

class RootErrors extends ChangeNotifier {
  RootErrors._();
  static final RootErrors instance = RootErrors._();

  RootErrorReport? _current;
  RootErrorReport? get current => _current;

  FlutterExceptionHandler? _previousFlutter;
  bool Function(Object, StackTrace)? _previousPlatform;
  ErrorWidgetBuilder? _previousBuilder;
  bool _installed = false;
  bool get installed => _installed;

  void install({bool release = kReleaseMode}) {
    if (!release || _installed) return;
    _installed = true;
    _previousFlutter = FlutterError.onError;
    _previousPlatform = PlatformDispatcher.instance.onError;
    _previousBuilder = ErrorWidget.builder;
    FlutterError.onError = (details) {
      FlutterError.dumpErrorToConsole(details);
      final library = details.library;
      final context = details.context?.toDescription();
      if (semanticsFlushFailure(details.exception, details.stack)) {
        _refreshSemantics();
        return;
      }
      if (rootErrorIsFatal(
        details.exception,
        library: library,
        context: context,
        stack: details.stack,
      )) {
        report(
          details.exception,
          details.stack,
          componentStack: _componentStack(details),
        );
      }
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('Uncaught error: $error\n$stack');
      if (rootErrorIsFatal(error, stack: stack)) report(error, stack);
      return true;
    };
    ErrorWidget.builder = (details) {
      report(
        details.exception,
        details.stack,
        componentStack: _componentStack(details),
      );
      return const SizedBox.shrink();
    };
  }

  bool _semanticsRefreshing = false;

  void _refreshSemantics() {
    if (_semanticsRefreshing) return;
    _semanticsRefreshing = true;
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) {
      void mark(RenderObject object) {
        object.markNeedsSemanticsUpdate();
        object.visitChildren(mark);
      }

      binding.renderViews.forEach(mark);
      binding.addPostFrameCallback((_) => _semanticsRefreshing = false);
    }, debugLabel: 'RootErrors.refreshSemantics');
  }

  void uninstall() {
    if (!_installed) return;
    _installed = false;
    FlutterError.onError = _previousFlutter;
    PlatformDispatcher.instance.onError = _previousPlatform;
    if (_previousBuilder != null) ErrorWidget.builder = _previousBuilder!;
    _previousFlutter = null;
    _previousPlatform = null;
    _previousBuilder = null;
    _semanticsRefreshing = false;
  }

  void report(Object error, StackTrace? stack, {String? componentStack}) {
    if (_current != null) return;
    _current = RootErrorReport(
      message: error is FlutterError
          ? error.toStringDeep().trim()
          : error.toString(),
      stack: stack == null || stack == StackTrace.empty
          ? null
          : stack.toString().trim(),
      componentStack: componentStack,
    );
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) => notifyListeners());
    // ignore: raft_lints/avoid_unreviewed_idle_work -- Single request after a state change; nothing re-requests from the callback.
    binding.scheduleFrame();
  }

  void clear() {
    if (_current == null) return;
    _current = null;
    notifyListeners();
  }

  static String? _componentStack(FlutterErrorDetails details) {
    final context = details.context?.toDescription();
    final collected = details.informationCollector?.call() ?? const [];
    final lines = [
      if (context != null && context.isNotEmpty) context,
      for (final node in collected) node.toStringDeep().trim(),
    ].where((line) => line.isNotEmpty).toList();
    return lines.isEmpty ? null : '\n${lines.join('\n')}';
  }
}

/// is recorded the fallback page replaces the app; "Reload app" remounts it.
class RootErrorBoundary extends StatefulWidget {
  RootErrorBoundary({super.key, required this.child, RootErrors? errors})
    : errors = errors ?? _shared;
  final Widget child;
  final RootErrors errors;
  static RootErrors get _shared => RootErrors.instance;

  @override
  State<RootErrorBoundary> createState() => _RootErrorBoundaryState();
}

class _RootErrorBoundaryState extends State<RootErrorBoundary> {
  int generation = 0;

  @override
  void initState() {
    super.initState();
    widget.errors.addListener(changed);
  }

  @override
  void didUpdateWidget(covariant RootErrorBoundary oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.errors, widget.errors)) {
      oldWidget.errors.removeListener(changed);
      widget.errors.addListener(changed);
    }
  }

  @override
  void dispose() {
    widget.errors.removeListener(changed);
    super.dispose();
  }

  void changed() {
    if (mounted) setState(() {});
  }

  void reload() {
    generation++;
    widget.errors.clear();
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.errors.current;
    if (report == null) {
      return KeyedSubtree(key: ValueKey(generation), child: widget.child);
    }
    return _RootErrorApp(report: report, onReload: reload);
  }
}

class _RootErrorApp extends StatelessWidget {
  const _RootErrorApp({required this.report, required this.onReload});
  final RootErrorReport report;
  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) {
    final appearance = storedAppearance();
    final device = WidgetsBinding.instance.platformDispatcher.locale;
    final chinese = device.languageCode == 'zh';
    return MaterialApp(
      title: 'Raft',
      debugShowCheckedModeBanner: false,
      locale: chinese ? const Locale('zh', 'CN') : const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('zh', 'CN')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: raftTheme(),
      darkTheme: raftTheme(dark: true),
      themeMode: appearance.mode,
      builder: (context, child) =>
          RaftNativeDisplayFeatures(child: RaftTextScaling(child: child!)),
      home: RaftRootErrorFallback(
        message: '',
        stack: report.details,
        componentStack: report.componentStack,
        componentStackOpen: false,
        onReload: onReload,
      ),
    );
  }
}
