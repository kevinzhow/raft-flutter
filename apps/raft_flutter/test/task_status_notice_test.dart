// Web v1.71.2 task/taskStatusNotice.ts + shared/src/taskStatusNotice.ts: a
// task status line's actionMetadata is worded in the reader's language.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/task_status_notice.dart';
import 'package:raft_ui/raft_ui.dart';

const _actorId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const _serverId = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';

Map<String, dynamic> _meta({
  Object? kind = 'task-status',
  Object? version = 1,
  Object? taskNumber = 7,
  Object? actor = const {'kind': 'agent', 'id': _actorId, 'fallback': 'Cody'},
  Object? status = 'done',
  Object? title = 'Fix header',
  Object? backlogReason,
}) => {
  'kind': kind,
  'version': version,
  'taskNumber': taskNumber,
  'actor': actor,
  'status': status,
  'title': title,
  'backlogReason': ?backlogReason,
};

RaftMessage _line(Map<String, dynamic> meta, {String? content}) => RaftMessage({
  'id': 'm1',
  'messageType': 'system',
  'content': content ?? 'record line',
  'actionMetadata': meta,
});

Widget _app(Widget Function(BuildContext) builder, {bool zh = false}) =>
    MaterialApp(
      locale: zh ? const Locale('zh') : null,
      supportedLocales: zh ? const [Locale('zh')] : const [Locale('en', 'US')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: raftTheme(),
      home: Builder(builder: builder),
    );

void main() {
  test('reads a valid task status notice, backlog reason only on backlog', () {
    expect(readTaskStatusNotice(_line(_meta()))?.title, 'Fix header');
    final backlog = readTaskStatusNotice(
      _line(_meta(status: 'backlog', backlogReason: 'Waits for the API')),
    );
    expect(backlog?.status, 'backlog');
    expect(backlog?.backlogReason, 'Waits for the API');
    expect(
      readTaskStatusNotice(_line(_meta(status: 'todo')))?.backlogReason,
      isNull,
    );
    // A human actor with a server id is fine too.
    expect(
      readTaskStatusNotice(
        _line(
          _meta(
            actor: {
              'kind': 'user',
              'id': _actorId,
              'serverId': _serverId,
              'fallback': 'dana',
            },
          ),
        ),
      )?.actorName,
      'dana',
    );
  });

  test('unreadable metadata keeps the recorded content', () {
    final invalid = <Map<String, dynamic>>[
      _meta(kind: 'task-assignment'),
      _meta(version: 2),
      _meta(taskNumber: 0),
      _meta(taskNumber: '7'),
      _meta(status: 'cancelled'),
      _meta(status: 'in_progress', backlogReason: 'only backlog has one'),
      _meta(title: '  '),
      _meta(title: 'two\nlines'),
      _meta(title: 'x' * 501),
      _meta(
        actor: {
          'kind': 'agent',
          'id': _actorId.toUpperCase(),
          'fallback': 'Cody',
        },
      ),
      _meta(actor: {'kind': 'machine', 'id': _actorId, 'fallback': 'Cody'}),
      _meta(
        actor: {
          'kind': 'agent',
          'id': _actorId,
          'serverId': 'not-a-uuid',
          'fallback': 'Cody',
        },
      ),
      _meta(actor: {'kind': 'agent', 'id': _actorId, 'fallback': ' '}),
    ];
    for (final (index, meta) in invalid.indexed) {
      expect(
        readTaskStatusNotice(_line(meta)),
        isNull,
        reason: 'case $index: $meta',
      );
    }
    expect(
      readTaskStatusNotice(RaftMessage({'id': 'm2', 'messageType': 'system'})),
      isNull,
    );
  });

  testWidgets('the line is worded in English and Chinese', (t) async {
    Future<String> shown(Map<String, dynamic> meta, {bool zh = false}) async {
      late String text;
      await t.pumpWidget(
        _app((context) {
          text = taskStatusNoticeLine(
            context,
            readTaskStatusNotice(_line(meta))!,
          );
          return Text(text);
        }, zh: zh),
      );
      return text;
    }

    expect(await shown(_meta()), '✅ Cody moved #7 "Fix header" to Done');
    expect(
      await shown(_meta(status: 'backlog', backlogReason: 'Waits for API')),
      'Cody moved #7 to Backlog: Waits for API',
    );
    expect(await shown(_meta(status: 'backlog')), 'Cody moved #7 to Backlog');
    expect(
      await shown(_meta(status: 'in_review', title: 'Fix header'), zh: true),
      '👀 Cody 把 #7「Fix header」的状态改为待确认',
    );
    expect(
      await shown(_meta(status: 'backlog', backlogReason: '等 API'), zh: true),
      'Cody 把 #7 的状态改为暂缓：等 API',
    );
  });
}
