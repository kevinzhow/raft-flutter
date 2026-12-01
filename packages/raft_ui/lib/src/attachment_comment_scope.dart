import 'package:flutter/widgets.dart';

typedef RaftCommentAnchor = Map<String, dynamic>;

const raftCommentQuoteLimit = 400;

String? raftCommentQuote(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return null;
  return trimmed.length > raftCommentQuoteLimit
      ? '${trimmed.substring(0, raftCommentQuoteLimit)}…'
      : trimmed;
}

class RaftAttachmentCommentState extends ChangeNotifier {
  bool _commentMode = false;
  RaftCommentAnchor? _pending;

  VoidCallback? openPanel;

  bool Function(RaftCommentAnchor anchor)? jumpHandler;

  Future<bool> Function(RaftCommentAnchor anchor)? asyncJumpHandler;

  Future<bool> jumpAsync(RaftCommentAnchor anchor) async {
    final handler = asyncJumpHandler;
    return handler == null ? jump(anchor) : await handler(anchor);
  }

  num? Function(RaftCommentAnchor anchor)? orderHandler;

  num? order(RaftCommentAnchor anchor) => orderHandler?.call(anchor);

  bool get commentMode => _commentMode;
  set commentMode(bool value) {
    if (_commentMode == value && (value || _pending == null)) return;
    _commentMode = value;
    if (!value) _pending = null;
    notifyListeners();
  }

  RaftCommentAnchor? get pendingAnchor => _pending;

  void pushAnchor(RaftCommentAnchor anchor) {
    _pending = anchor;
    openPanel?.call();
    notifyListeners();
  }

  void clearAnchor({bool afterFrame = false}) {
    if (_pending == null) return;
    _pending = null;
    if (afterFrame) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (hasListeners) notifyListeners();
      });
    } else {
      notifyListeners();
    }
  }

  bool jump(RaftCommentAnchor anchor) => jumpHandler?.call(anchor) ?? false;
}

class RaftAttachmentCommentScope
    extends InheritedNotifier<RaftAttachmentCommentState> {
  const RaftAttachmentCommentScope({
    super.key,
    required RaftAttachmentCommentState state,
    required super.child,
  }) : super(notifier: state);

  static RaftAttachmentCommentState? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<RaftAttachmentCommentScope>()
      ?.notifier;

  static RaftAttachmentCommentState? read(BuildContext context) => context
      .getInheritedWidgetOfExactType<RaftAttachmentCommentScope>()
      ?.notifier;
}
