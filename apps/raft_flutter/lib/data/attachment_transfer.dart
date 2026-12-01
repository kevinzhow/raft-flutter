import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

@immutable
class AttachmentTransferProgress {
  const AttachmentTransferProgress(this.received, [this.total]);

  static const connecting = AttachmentTransferProgress(0);
  final int received;
  final int? total;
  @override
  bool operator ==(Object other) =>
      other is AttachmentTransferProgress &&
      received == other.received &&
      total == other.total;
  @override
  int get hashCode => Object.hash(received, total);
}

class AttachmentTransfer extends ValueNotifier<AttachmentTransferProgress?> {
  AttachmentTransfer({this.interval = const Duration(milliseconds: 100)})
    : super(null);
  final Duration interval;
  Timer? _timer;
  AttachmentTransferProgress? _pending;
  bool _closed = false;

  void report(int received, int total) {
    if (_closed) return;
    final next = AttachmentTransferProgress(received, total > 0 ? total : null);
    if (_timer == null) {
      value = next;
      _timer = Timer(interval, _tick);
    } else {
      _pending = next;
    }
  }

  void _tick() {
    _timer = null;
    final next = _pending;
    _pending = null;
    if (next == null || _closed) return;
    value = next;
    _timer = Timer(interval, _tick);
  }

  void flush() {
    final next = _pending;
    _pending = null;
    if (next != null && !_closed) value = next;
  }

  void close() {
    _closed = true;
    _timer?.cancel();
    _timer = null;
    _pending = null;
  }

  @override
  void dispose() {
    close();
    super.dispose();
  }
}

enum AttachmentFetchPhase { transfer, waitingForAddress }

class AttachmentFetchToken extends CancelToken {
  AttachmentFetchToken(this.report, {this.reportPhase});

  final void Function(int received, int total) report;

  final void Function(AttachmentFetchPhase)? reportPhase;
}

extension AttachmentProgressSink on CancelToken {
  void reportAttachmentPhase(AttachmentFetchPhase phase) {
    if (this case AttachmentFetchToken(:final reportPhase)) {
      reportPhase?.call(phase);
    }
  }

  void Function(int received, int total)? get progressSink {
    final token = this;
    return token is AttachmentFetchToken ? token.report : null;
  }
}
