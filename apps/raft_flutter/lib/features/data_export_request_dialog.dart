// Asking for a data export (Web v1.45.0 features/settings/dataExport/
// DataExportRequestDialog.tsx, and the scope steps of
// account/DataExportSection.tsx and administration/ServerDataPrivacySection.tsx):
// the scope step, then the proof the server asks for: a fresh second step
// with two-step verification on, otherwise the password or an emailed code.
// A refusal the steps do not answer shows as a banner on the step.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/cause_notice.dart';
import '../data/workspace_controller.dart';
import 'account_security_answer.dart';
import 'agent_detail_view.dart' show agentTimeFormatter;
import 'account_security_dialogs.dart';
import 'data_export_presentation.dart';
import 'management_support.dart' show pageIdentity;
import 'second_factor_step_up.dart';

/// What the scope step of one kind of export shows.
sealed class DataExportScopeStep {
  const DataExportScopeStep();
}

/// A personal export: all the person's servers or the ones they choose, their
/// files, and other people's messages where the server's owner allows it.
class PersonalDataExportScopeStep extends DataExportScopeStep {
  const PersonalDataExportScopeStep({
    required this.servers,
    required this.contextServerIds,
  });

  /// The person's servers, to choose from.
  final List<({String id, String name})> servers;

  /// Those whose owner allows other people's messages in a member's export.
  final List<String> contextServerIds;
}

/// A server export: what it would hold now, and its files or not.
class ServerDataExportScopeStep extends DataExportScopeStep {
  const ServerDataExportScopeStep({required this.closed});

  /// A closed server: its export holds its full history, the only one it takes.
  final bool closed;
}

/// Whose exports [mount] holds right now. The person's own are the
/// account's: they carry no workspace, and opening another server does not
/// change them. A server's are the server's, and its role decides who may ask.
String dataExportFence(WorkspaceController w, DataExportMount mount) =>
    mount.kind == DataExportKind.personal
    ? '${w.client.authenticationGeneration}|${w.client.user?.id}'
    : pageIdentity(w);

/// Asks for an export. True when the server took the request (202). The
/// dialog belongs to the account (and, for a server's, the server and role)
/// it was opened for: when that changes it closes, and nothing typed for the
/// one before is sent for the next.
Future<bool?> showDataExportRequest(
  BuildContext context, {
  required WorkspaceController controller,
  required DataExportMount mount,

  /// Localized by the caller.
  required String title,
  required DataExportScopeStep scope,
}) async {
  final fence = dataExportFence(controller, mount);
  final client = controller.client;
  BuildContext? routeContext;
  void close() {
    final current = routeContext;
    if (current == null || !current.mounted) return;
    final route = ModalRoute.of(current);
    if (route != null && route.isActive) {
      Navigator.of(current).removeRoute(route);
    }
  }

  void changed() {
    if (dataExportFence(controller, mount) != fence) close();
  }

  controller.addListener(changed);
  try {
    return await showSecondFactorStep<bool>(
      context,
      label: title,
      builder: (context) {
        routeContext = context;
        return _DataExportRequestDialog(
          controller: controller,
          client: client,
          fence: fence,
          close: close,
          mount: mount,
          title: title,
          scope: scope,
        );
      },
    );
  } finally {
    controller.removeListener(changed);
  }
}

/// The password and code failures the step-up copy words itself (a wrong
/// password, a lock); anything else is this dialog's banner.
const _answerFailures = {
  'password_incorrect',
  'reauth_locked',
  'second_factor_locked',
};

enum _Step { scope, password, emailCode }

class _DataExportRequestDialog extends StatefulWidget {
  const _DataExportRequestDialog({
    required this.controller,
    required this.client,
    required this.fence,
    required this.close,
    required this.mount,
    required this.title,
    required this.scope,
  });

  final WorkspaceController controller;

  /// The client and [dataExportFence] the dialog was opened under.
  final RaftClient client;
  final String fence;

  /// Takes the dialog away, as when the scope changes.
  final VoidCallback close;
  final DataExportMount mount;
  final String title;
  final DataExportScopeStep scope;

  @override
  State<_DataExportRequestDialog> createState() =>
      _DataExportRequestDialogState();
}

class _DataExportRequestDialogState extends State<_DataExportRequestDialog>
    with SecondFactorAnswerState {
  WorkspaceController get w => widget.controller;
  RaftClient get client => widget.client;

  /// Still the account (and server) the dialog was opened for. Checked
  /// before anything is sent and after every answer: a password typed for
  /// one account is never sent for another.
  bool get inScope => dataExportFence(w, widget.mount) == widget.fence;

  /// Whether to go on: closes the dialog when the scope moved.
  bool stay() {
    if (!mounted) return false;
    if (inScope) return true;
    widget.close();
    return false;
  }

  _Step step = _Step.scope;
  bool codeSent = false, sending = false;

  // The personal scope step.
  bool allServers = true, includeFiles = false, includeContext = false;
  final chosen = <String>{};

  /// "Choose at least one server.", while that is still so.
  final scopeError = CauseNotice();
  final search = TextEditingController();
  final searchFocus = FocusNode();

  // The server scope step.
  ServerDataExportSummary? summary;
  bool summaryFailed = false;

  String get email => client.user?.string('email') ?? '';

  @override
  void initState() {
    super.initState();
    if (widget.scope is ServerDataExportScopeStep) unawaited(readSummary());
  }

  @override
  void dispose() {
    search.dispose();
    searchFocus.dispose();
    super.dispose();
  }

  Future<void> readSummary() async {
    if (!stay()) return;
    try {
      final read = await client.serverDataExportSummary(widget.mount);
      if (stay()) setState(() => summary = read);
    } catch (_) {
      // It can still be asked for: the dialog says the count is missing.
      if (stay()) setState(() => summaryFailed = true);
    }
  }

  DataExportScope get scope => switch (widget.scope) {
    PersonalDataExportScopeStep(:final contextServerIds) =>
      PersonalDataExportScope(
        serverIds: allServers ? null : chosen.toList(),
        // Context is asked for only where a server in scope allows it.
        includeContext: includeContext && contextOffered(contextServerIds),
        includeFiles: includeFiles,
      ),
    ServerDataExportScopeStep(:final closed) => ServerDataExportScope(
      includeFiles: includeFiles,
      fullHistoryAfterClose: closed,
    ),
  };

  bool contextOffered(List<String> allowed) => allServers
      ? allowed.isNotEmpty
      : chosen.any((id) => allowed.contains(id));

  /// False keeps the dialog on the scope step, with the reason under the list.
  bool validate() {
    if (widget.scope is PersonalDataExportScopeStep &&
        !allServers &&
        chosen.isEmpty) {
      setState(
        () => scopeError.raise(
          raftText(context, 'Choose at least one server.'),
          whileTrue: () => !allServers && chosen.isEmpty,
        ),
      );
      return false;
    }
    return true;
  }

  Future<void> submit(DataExportProof proof) => attempt(
    () async {
      await withSecondFactorStepUp(
        context,
        client,
        () => client.requestDataExport(widget.mount, scope, proof: proof),
        reason: StepUpReason.dataExport,
      );
      if (mounted) Navigator.of(context).pop(true);
    },
    client: client,
    kind: step == _Step.emailCode
        ? SecondFactorAnswerKind.totp
        : SecondFactorAnswerKind.password,
    handled: (error) {
      if (isSecondFactorStepUpCancelled(error) || !stay()) return true;
      if (_answerFailures.contains(SecondFactorFailure.of(error).code)) {
        return false;
      }
      final refusal = DataExportRefusal.of(error);
      switch (refusal.kind) {
        case DataExportRefusalKind.reauthPassword:
          setState(() {
            step = _Step.password;
            answer.clear();
          });
        case DataExportRefusalKind.reauthEmailCode:
          setState(() {
            step = _Step.emailCode;
            codeSent = false;
            answer.clear();
          });
        case DataExportRefusalKind.emailCodeInvalid:
          setState(
            () => fieldError = raftText(
              context,
              "That code didn't work. Check the email or ask for a new code.",
            ),
          );
        default:
          setState(
            () => bannerError = dataExportRefusalText(
              context,
              agentTimeFormatter(context, w),
              widget.mount,
              refusal,
            ),
          );
      }
      return true;
    },
  );

  Future<void> sendCode() async {
    if (sending || busy || !stay()) return;
    setState(() {
      sending = true;
      fieldError = bannerError = null;
    });
    try {
      await client.sendDataExportEmailCode(widget.mount);
      if (!stay()) return;
      answer.clear();
      setState(() => codeSent = true);
    } catch (error) {
      if (!stay()) return;
      // One went out a moment ago: it still works, so ask for it.
      if (SecondFactorFailure.of(error).code == 'email_code_recently_sent') {
        setState(() => codeSent = true);
      } else {
        setState(
          () => bannerError = raftText(
            context,
            "Couldn't request the export. Try again.",
          ),
        );
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  void commit() {
    // Enter while a code is being sent or the request is in flight does
    // nothing; the field is disabled then too.
    if (sending || busy || !stay()) return;
    switch (step) {
      case _Step.scope:
        if (validate()) unawaited(submit(const DataExportProof.none()));
      case _Step.password:
        if (answer.text.isNotEmpty) {
          unawaited(submit(DataExportProof.password(answer.text)));
        }
      case _Step.emailCode:
        if (!codeSent) {
          unawaited(sendCode());
        } else if (entered.isNotEmpty) {
          unawaited(submit(DataExportProof.emailCode(entered)));
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final working = busy || sending;
    final sendingCode = step == _Step.emailCode && !codeSent;
    return SecondFactorStepDialog(
      key: ValueKey('data-export-dialog-${step.name}'),
      title: widget.title,
      busy: working,
      actions: [
        secondFactorCancel(context, busy: working),
        secondFactorCommit(
          context,
          key: const ValueKey('data-export-submit'),
          label: sendingCode
              ? raftText(context, 'Send code')
              : raftText(context, 'Request export'),
          busy: working,
          onPressed: step == _Step.password && answer.text.isEmpty
              ? null
              : commit,
        ),
      ],
      children: [
        if (step == _Step.scope) ...scopeChildren(context, working),
        if (step == _Step.password)
          SecondFactorAnswerField(
            kind: SecondFactorAnswerKind.password,
            controller: answer,
            enabled: !working,
            error: fieldError,
            onChanged: changed,
            onSubmitted: commit,
          ),
        if (sendingCode)
          RaftDialogDescription(
            raftFormat(context, "We'll email a code to {email}.", {
              'email': email,
            }),
          ),
        if (step == _Step.emailCode && codeSent) ...[
          SecondFactorAnswerField(
            kind: SecondFactorAnswerKind.totp,
            label: raftFormat(context, 'Code sent to {email}', {
              'email': email,
            }),
            controller: answer,
            enabled: !working,
            error: fieldError,
            onChanged: changed,
            onSubmitted: commit,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: RaftAuthTextLink(
              key: const ValueKey('data-export-email-resend'),
              label: raftText(context, 'Send a new code'),
              onTap: working ? null : () => unawaited(sendCode()),
            ),
          ),
        ],
        if (bannerError case final text?)
          secondFactorBanner(
            text,
            key: const ValueKey('data-export-dialog-banner'),
          ),
      ],
    );
  }

  List<Widget> scopeChildren(BuildContext context, bool working) =>
      switch (widget.scope) {
        PersonalDataExportScopeStep(:final servers, :final contextServerIds) =>
          [
            RaftDialogDescription(
              raftText(
                context,
                "Not included: other people's files and app data such as tasks and Artifacts. Other people's messages only when you include them, in the servers whose owner allows it. For anything else, write to us.",
              ),
            ),
            RaftField(
              label: raftText(context, 'Servers to export'),
              child: RaftRadioGroup<bool>(
                value: allServers,
                onChanged: working
                    ? null
                    : (value) => setState(() {
                        allServers = value;
                      }),
                children: [
                  RaftRadioGroupItem<bool>(
                    key: const ValueKey('data-export-scope-all'),
                    value: true,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    child: Text(raftText(context, 'All my servers')),
                  ),
                  RaftRadioGroupItem<bool>(
                    key: const ValueKey('data-export-scope-chosen'),
                    value: false,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    child: Text(raftText(context, 'Only the servers I choose')),
                  ),
                ],
              ),
            ),
            if (!allServers)
              RaftField(
                key: const ValueKey('data-export-servers'),
                label: raftText(context, 'Servers'),
                error: scopeError.message,
                // Nothing matches what was typed (Web `ChoiceList`
                // `noMatchLabel`).
                hint: matching(servers).isEmpty
                    ? raftText(context, 'No matches')
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  spacing: RaftSpace.x2,
                  children: [
                    RaftSearchInput(
                      controller: search,
                      focusNode: searchFocus,
                      hint: raftText(context, 'Search servers'),
                      clearLabel: raftText(context, 'Clear search'),
                      onClear: () => setState(search.clear),
                      onChanged: (_) => setState(() {}),
                    ),
                    for (final server in matching(servers))
                      RaftCheckboxRow(
                        key: ValueKey('data-export-server-${server.id}'),
                        title: server.name,
                        value: chosen.contains(server.id),
                        onChanged: working
                            ? null
                            : (on) => setState(() {
                                if (on == true) {
                                  chosen.add(server.id);
                                } else {
                                  chosen.remove(server.id);
                                }
                              }),
                      ),
                  ],
                ),
              ),
            RaftCheckboxRow(
              key: const ValueKey('data-export-include-files'),
              title: raftText(context, 'Include the files I uploaded'),
              value: includeFiles,
              onChanged: working
                  ? null
                  : (on) => setState(() => includeFiles = on == true),
            ),
            if (contextOffered(contextServerIds))
              RaftCheckboxRow(
                key: const ValueKey('data-export-include-context'),
                title: raftText(
                  context,
                  "Include other people's messages where allowed",
                ),
                value: includeContext,
                onChanged: working
                    ? null
                    : (on) => setState(() => includeContext = on == true),
              ),
          ],
        ServerDataExportScopeStep(:final closed) => [
          if (!closed)
            RaftDialogDescription(
              raftText(
                context,
                'The messages in public channels, with their threads and task conversations, and who wrote them (names only), as JSON files in a zip. The other owners are told.',
              ),
            ),
          RaftDialogDescription(
            raftText(
              context,
              'Not included: private channels, direct messages, channels shared with other servers, and app data such as tasks and Artifacts.',
            ),
          ),
          Column(
            key: const ValueKey('server-data-export-summary'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: RaftSpace.x1,
            children: [for (final line in summaryLines(context)) Text(line)],
          ),
          RaftCheckboxRow(
            key: const ValueKey('server-data-export-include-files'),
            title: raftText(context, 'Include the files'),
            description: raftText(
              context,
              "Without them, the archive lists each file's name and size. With them, it gets bigger and may come in several parts.",
            ),
            value: includeFiles,
            onChanged: working
                ? null
                : (on) => setState(() => includeFiles = on == true),
          ),
        ],
      };

  List<({String id, String name})> matching(
    List<({String id, String name})> servers,
  ) {
    final needle = search.text.trim().toLowerCase();
    return needle.isEmpty
        ? servers
        : [
            for (final server in servers)
              if (server.name.toLowerCase().contains(needle)) server,
          ];
  }

  List<String> summaryLines(BuildContext context) {
    if (summaryFailed) {
      return [
        raftText(
          context,
          "Couldn't count what the export will hold. You can still ask for it.",
        ),
      ];
    }
    final read = summary;
    return read == null
        ? [raftText(context, 'Counting what the export will hold…')]
        : dataExportSummaryLines(context, agentTimeFormatter(context, w), read);
  }
}
