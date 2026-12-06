// A Worker's ended record (Web 1.45 WorkerEndedRecordRow.tsx; server
// services/workerEndedRecord.ts): the one system message (`worker.ended`) a
// Worker's end leaves in its conversation. An event row, not a chat message:
// its time and the server's text on one line, which a tap opens to the whole
// text (the note can run to 500 characters; a phone has no hover).
import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

/// The ended record's `systemSubtype`.
const workerEndedRecordSubtype = 'worker.ended';

bool isWorkerEndedRecord(RaftMessage message) =>
    message.string('messageType') == 'system' &&
    message.json['systemSubtype'] == workerEndedRecordSubtype;

class WorkerEndedRecordRow extends StatefulWidget {
  const WorkerEndedRecordRow({
    super.key,
    required this.time,
    required this.content,
  });

  final String time, content;

  @override
  State<WorkerEndedRecordRow> createState() => _WorkerEndedRecordRowState();
}

class _WorkerEndedRecordRowState extends State<WorkerEndedRecordRow> {
  bool open = false;

  @override
  Widget build(BuildContext context) {
    return RaftSystemMessageGroup(
      toggleKey: const ValueKey('worker-ended-record-toggle'),
      summary: widget.time.isEmpty
          ? widget.content
          : '${widget.time}  ${widget.content}',
      expanded: open,
      onToggle: () => setState(() => open = !open),
      children: [
        RaftSystemMessageNote(
          key: const ValueKey('worker-ended-record-text'),
          text: widget.content,
        ),
      ],
    );
  }
}
