import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../platform/media_failure.dart';

class MediaFailureActions {
  const MediaFailureActions({this.retry = false, this.networkSettings = false});
  final bool retry, networkSettings;

  static MediaFailureActions of(MediaFailure? failure) =>
      switch (failure?.kind ?? MediaFailureKind.unknown) {
        MediaFailureKind.proxyUnreachable ||
        MediaFailureKind.proxyAuth ||
        MediaFailureKind.network => const MediaFailureActions(
          retry: true,
          networkSettings: true,
        ),
        MediaFailureKind.expired ||
        MediaFailureKind.unknown => const MediaFailureActions(retry: true),
        MediaFailureKind.notFound ||
        MediaFailureKind.unsupported => const MediaFailureActions(),
      };
}

String mediaFailureMessage(
  BuildContext context,
  MediaFailure? failure, {
  required bool video,
}) {
  final proxy = failure?.proxy;
  var kind = failure?.kind ?? MediaFailureKind.unknown;
  if ((kind == MediaFailureKind.proxyUnreachable ||
          kind == MediaFailureKind.proxyAuth) &&
      (proxy == null || proxy.isEmpty)) {
    kind = MediaFailureKind.network;
  }
  return raftFormat(
    context,
    switch (kind) {
      MediaFailureKind.proxyUnreachable => 'Cannot reach the proxy {proxy}. Check Network settings, then try again.',
      MediaFailureKind.proxyAuth => 'The proxy {proxy} needs a username and password. Check Network settings.',
      MediaFailureKind.network =>
        'Cannot reach the server. Check your connection and try again.',
      MediaFailureKind.expired =>
        'This link has expired or access was denied. Try again.',
      MediaFailureKind.notFound => 'This file is no longer available.',
      MediaFailureKind.unsupported when video =>
        'This video may use a codec this browser cannot preview.',
      MediaFailureKind.unsupported =>
        'This audio may use a codec this app cannot play.',
      MediaFailureKind.unknown => 'The media could not be played.',
    },
    {'proxy': proxy ?? ''},
  );
}
