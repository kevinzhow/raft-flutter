// Debug/profile-only entrypoint: the production RaftApp (real MainActivity,
// phone shell, composer) on perf-lab fixtures, no login, with Alice's own
// last message editable (message_edit_delete_v0 on). A driver long-presses
// the message, picks Edit and checks the keyboard on the device; every change
// of the composer / edit box state is logged as one `PR7 ...` line so the
// driver reads it from logcat. Never built into the release app.
//
//   tool/flutter build apk --profile --target-platform android-x64 \
//     --android-project-arg=raftApplicationIdSuffix=.linkperf \
//     -t integration_test/message_phone_edit_main.dart
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/feature_flag_client_facts.dart';
import 'package:raft_flutter/data/source_time_formatter.dart';
import 'package:raft_flutter/main.dart' as app;
import 'package:raft_flutter/platform/android_performance_hint.dart';
import 'package:raft_flutter/platform/app_services.dart';
import 'package:raft_flutter/platform/native_sharing.dart';
import 'package:raft_ui/raft_ui.dart' show RaftMessageTile;
import 'package:shared_preferences/shared_preferences.dart';

import 'perf_lab/fixtures.dart';
import 'perf_lab/navigation_host.dart';

const _id = 'ed-own';

Future<void> main() async {
  RaftWidgetsFlutterBinding.ensureInitialized();
  await initializeSourceTimeFormatting();
  await DevicePreferences.load();
  final channel = LabChannel('ed', List.filled(12, 'plain'));
  // Alice's own message, last in the channel. Its edit window is an hour
  // long so a slow emulator does not race the real two minutes.
  final now = DateTime.now().toUtc();
  final until = now.add(const Duration(hours: 1));
  channel.rows.last.addAll({
    'id': _id,
    'senderId': 'alice',
    'senderName': 'Alice Zhang',
    'createdAt': now.subtract(const Duration(seconds: 20)).toIso8601String(),
    'mutableUntil': until.toIso8601String(),
    'content': 'Draft the release notes for Friday',
  });
  final images = await LabImages.start();
  final (seed, api, client) = await labWorkspace(
    [channel],
    images,
    mobile: true,
    ownsClient: false,
  );
  seed.dispose();
  api.routes['GET /auth/me'] = (_) => {
    'id': 'alice',
    'name': 'Alice Zhang',
    'email': 'alice@example.invalid',
    'emailVerified': true,
    'displayLanguage': 'en',
  };
  api.routes['GET /servers'] = (_) => [
    {'id': 's1', 'name': 'Lab', 'slug': 'lab', 'role': 'owner'},
  ];
  api.routes['GET /channels/public'] = (_) => <dynamic>[];
  api.routes['GET /channels/ed'] = (_) => channel.record.json;
  api.routes['GET /channels/inbox'] = (_) => {'items': <dynamic>[]};
  api.routes['GET /channels/saved'] = (_) => {
    'globalTotal': 0,
    'saved': <dynamic>[],
  };
  api.routes['GET /channels/threads/followed'] = (_) => {
    'threads': <dynamic>[],
  };
  api.routes['GET /announcements/active'] = (_) => {
    'announcements': <dynamic>[],
  };
  api.routes['GET /product-feedback/tickets'] = (_) => {
    'unread_total': 0,
    'tickets': <dynamic>[],
  };
  api.routes['GET /tasks/server'] = (_) => {'tasks': <dynamic>[]};
  api.routes['POST /feature-flags/evaluate'] = (_) => {
    'evaluations': [
      {'key': RaftFeatureFlags.messageEditDelete, 'enabled': true},
    ],
  };
  var revision = 1, patches = 0, posts = 0;
  api.routes['GET /messages/$_id/edit'] = (_) => {
    'content': channel.rows.last['content'],
    'bodyRevision': '$revision',
    'mutableUntil': until.toIso8601String(),
  };
  api.routes['PATCH /messages/$_id'] = (o) {
    patches++;
    revision++;
    final content = (o.data as Map)['content'];
    debugPrint('PR7 PATCH $patches content=${_quote('$content')}');
    channel.rows.last['content'] = content;
    return {
      'messageId': _id,
      'bodyRevision': '$revision',
      'editedAt': DateTime.now().toUtc().toIso8601String(),
      'readBefore': {'agents': 0},
      'mutationWindowMs': 120000,
    };
  };
  api.routes['POST /v2/messages'] = (o) {
    posts++;
    final body = Map<String, dynamic>.from(o.data as Map);
    debugPrint('PR7 POST $posts content=${_quote('${body['content']}')}');
    return {
      'message': {
        ...labRow('ed', 'plain', 100 + posts, id: 'sent$posts'),
        'senderId': 'alice',
        'senderName': 'Alice Zhang',
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'content': body['content'],
      },
    };
  };
  SharedPreferences.setMockInitialValues({
    'raft.origin': client.origin,
    'raft.mode': 'light',
  });
  final dir = await Directory.systemTemp.createTemp('raft-phone-edit-');
  runApp(
    app.RaftApp(
      services: const AppServices.updatesDisabledForTestOrPreview(),
      sessionStore: client.sessionStore,
      createClient: (_, _, _) => client,
      initialLocation: Uri(path: '/s/lab/channel/ed'),
      nativeContent: LabNavigationContent(),
      nativeSharing: NativeSharing(supported: false),
      openWorkspaceCache: () async =>
          LabNavigationCache(File('${dir.path}/workspace.sqlite')),
    ),
  );
  var last = '', lastRects = '';
  Timer.periodic(const Duration(milliseconds: 250), (_) {
    final (line, rects) = _describe();
    if (line != last) {
      last = line;
      debugPrint('PR7 STATE $line');
    }
    if (rects != lastRects) {
      lastRects = rects;
      debugPrint('PR7 RECTS $rects');
    }
  });
}

String _quote(String text) => '"${text.replaceAll('\n', r'\n')}"';

/// One line of state: where the focus is (`box`: the edit's box, `composer`:
/// the conversation composer), the keyboard inset the app sees, whether the
/// Editing bar shows and the composer is visible, each field's text, caret
/// and composing range, and the edited row's text and tint. And one line of
/// the screen rectangles (physical pixels) a driver taps.
(String, String) _describe() {
  final root = WidgetsBinding.instance.rootElement;
  if (root == null) return ('no-tree', '');
  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  final ratio = view.devicePixelRatio;
  String? keyOf(Element e) => switch (e.widget.key) {
    ValueKey<String>(:final value) => value,
    _ => null,
  };
  var focus = 'none';
  final primary = FocusManager.instance.primaryFocus?.context;
  if (primary is Element) {
    focus = 'other';
    primary.visitAncestorElements((e) {
      final key = keyOf(e);
      if (key == null) return true;
      if (key.startsWith('message-edit-composer-')) {
        focus = 'box';
        return false;
      }
      if (key == 'compose-ed') {
        focus = 'composer';
        return false;
      }
      return true;
    });
  }
  var bar = false;
  bool? composerVisible;
  String? box, composer, row;
  final rects = <String, String>{};
  void rect(String name, Element e) {
    final object = e.renderObject;
    if (object is! RenderBox || !object.attached || !object.hasSize) return;
    final r = (object.localToGlobal(Offset.zero) & object.size);
    rects[name] =
        '${(r.left * ratio).round()},${(r.top * ratio).round()},'
        '${(r.right * ratio).round()},${(r.bottom * ratio).round()}';
  }

  String field(Element scope) {
    String? found;
    void visit(Element e) {
      if (found != null) return;
      if (e is StatefulElement && e.state is EditableTextState) {
        final value = (e.state as EditableTextState).textEditingValue;
        found =
            '${_quote(value.text)} sel=${value.selection.baseOffset}'
            '..${value.selection.extentOffset} composing='
            '${value.composing.start}..${value.composing.end}';
        return;
      }
      e.visitChildren(visit);
    }

    scope.visitChildren(visit);
    return found ?? '-';
  }

  void walk(Element e) {
    final key = keyOf(e);
    if (key == 'message-edit-bar') bar = true;
    if (key == 'conversation-composer' && e.widget is Visibility) {
      composerVisible = (e.widget as Visibility).visible;
    }
    if (key == 'message-edit-composer-$_id') {
      box = field(e);
      rect('box', e);
      void save(Element e) {
        if (keyOf(e) == 'composer-submit') rect('save', e);
        e.visitChildren(save);
      }

      e.visitChildren(save);
    }
    if (key == 'compose-ed') {
      composer = field(e);
      rect('composer', e);
    }
    if (key == 'message-menu-edit') rect('menu-edit', e);
    if (key == 'message-edit-cancel') rect('cancel', e);
    if (e.widget case RaftMessageTile(:final content, :final highlighted)
        when key != null && key.endsWith(_id)) {
      row = '${_quote(content)} tint=${highlighted ? 1 : 0}';
      rect('row', e);
    }
    e.visitChildren(walk);
  }

  root.visitChildren(walk);
  final inset = view.viewInsets.bottom.round();
  return (
    'focus=$focus inset=$inset bar=${bar ? 1 : 0} composerVisible='
        '${composerVisible ?? '-'} box=${box ?? '-'} composer=${composer ?? '-'}'
        ' row=${row ?? '-'}',
    [for (final MapEntry(:key, :value) in rects.entries) '$key=$value']
        .join(' '),
  );
}
