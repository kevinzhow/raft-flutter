import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/cause_notice.dart';
import '../data/device_login_approval.dart';
import '../data/user_error.dart';
import 'account_security_answer.dart';
import 'account_security_dialogs.dart';
import 'second_factor_step_up.dart';

const deviceApprovalTitle = 'Approve device login';
const _proofNotice =
    "Two-step verification is on for this account. Verify it's you before approving a device login.";
const _unsupportedGrant =
    "This kind of device login isn't supported here. Update the program you started it from, then start the login again.";
const _registrantMoves =
    "This machine also becomes registered to you: you can then delete this Computer, you hold adoption rights on it, its old machine key, if it had one, is retired and stays refused, it appears in your legacy machines list, and you are the person named to ask when someone can't view an agent's context on it.";

Future<bool?> showDeviceLoginApproval(
  BuildContext context, {
  required RaftClient client,
  required bool Function() accepts,
  required Listenable accountChanges,
}) => showSecondFactorStep<bool>(
  context,
  label: deviceApprovalTitle,
  builder: (context) => ListenableBuilder(
    listenable: accountChanges,
    builder: (context, _) => accepts()
        ? DeviceLoginApprovalDialog(client: client, accepts: accepts)
        : SecondFactorStepDialog(
            title: 'Account changed',
            actions: [secondFactorDone(context)],
            children: const [
              RaftDialogDescription(
                'The active account changed. Reopen this form.',
              ),
            ],
          ),
  ),
);

/// Reviews only device codes entered explicitly by the signed-in person.
class DeviceLoginApprovalDialog extends StatefulWidget {
  const DeviceLoginApprovalDialog({
    super.key,
    required this.client,
    required this.accepts,
  });

  final RaftClient client;
  final bool Function() accepts;

  @override
  State<DeviceLoginApprovalDialog> createState() =>
      _DeviceLoginApprovalDialogState();
}

enum _Submission { describe, approve, deny, verify }

class _DeviceLoginApprovalDialogState extends State<DeviceLoginApprovalDialog> {
  final input = TextEditingController();
  final failure = CauseNotice();
  final _failureBanner = GlobalKey();
  ManualDeviceLoginRequest? review;
  String? selected;
  _Submission? submitting;
  bool? approved;

  bool get busy => submitting != null;
  bool get active => mounted && widget.accepts();

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<bool> verify(List<SecondFactorMethod> methods) async {
    if (!active) return false;
    final complete = await showVerifyItsYou(
      context,
      widget.client,
      methods: methods,
      description: _proofNotice,
      centered: true,
      onSignInAgain: () {
        if (active) unawaited(widget.client.logout());
      },
      onAnswer: (answer) async {
        if (!active) throw const RaftApiException.staleScope();
        try {
          await widget.client.requestForAccount(
            'POST',
            '/auth/second-factor/step-up',
            data: answer.body,
            waitOut429: false,
          );
        } catch (error) {
          if (SecondFactorFailure.of(error).code !=
              'second_factor_not_enabled') {
            rethrow;
          }
        }
      },
    );
    return active && complete;
  }

  Future<void> describe() async {
    final code = manualDeviceCode(input.text);
    if (busy || !active || code == null) return;
    setState(() {
      submitting = _Submission.describe;
      failure.clear();
    });
    try {
      final request = await describeDeviceLogin(widget.client, code);
      if (active) setState(() => review = request);
    } catch (error) {
      if (active) showError(error, "This login couldn't be checked.");
    } finally {
      if (active) setState(() => submitting = null);
    }
  }

  Future<void> commit(bool approve) async {
    final request = review;
    final choice = selected;
    if (busy ||
        !active ||
        request == null ||
        (approve && request.grant != null && choice == null)) {
      return;
    }
    setState(() {
      submitting = approve ? _Submission.approve : _Submission.deny;
      failure.clear();
    });
    Future<void> send() => resolveDeviceLogin(
      widget.client,
      request,
      approve: approve,
      selected: choice,
    );
    try {
      try {
        await send();
      } catch (error) {
        if (!active) return;
        final methods = approve ? stepUpRequiredMethods(error) : null;
        if (methods == null) rethrow;
        setState(() => submitting = _Submission.verify);
        if (!await verify(methods) || !active) return;
        setState(() => submitting = _Submission.approve);
        await send();
      }
      if (active) setState(() => approved = approve);
    } catch (error) {
      if (!active) return;
      final reason = SecondFactorFailure.of(error).code;
      final needsChoice =
          reason == 'grant_selection_required' ||
          reason == 'grant_selection_not_allowed';
      if (needsChoice) {
        setState(() => selected = null);
      } else {
        reset(clearCode: false);
      }
      showError(
        error,
        approve
            ? 'Device login could not be approved.'
            : 'Device login could not be denied.',
      );
      if (needsChoice) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final banner = _failureBanner.currentContext;
          if (!active || banner == null) return;
          unawaited(
            Scrollable.ensureVisible(
              banner,
              alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
            ),
          );
        });
      }
    } finally {
      if (active) setState(() => submitting = null);
    }
  }

  void showError(Object error, String fallback) => setState(() {
    failure.raise(switch (error) {
      DeviceLoginReviewError.unsupportedGrant => _unsupportedGrant,
      DeviceLoginReviewError.unreadable => fallback,
      _ => userErrorText(
        error,
        fallback: fallback,
        codeText: {
          'user_code_invalid': 'That code is invalid. Check the code shown where you started this login and try again.',
          'expired': 'That code has expired. Start the login again.',
          'already_resolved': 'That login request was already approved or denied. Start the login again if needed.',
          'grant_selection_required':
              review?.grant?.kind == DeviceLoginGrantKind.agentKey
              ? 'Choose an agent first.'
              : 'Choose a server first.',
          'grant_selection_not_allowed':
              review?.grant?.kind == DeviceLoginGrantKind.agentKey
              ? "You can't give that agent a key. Choose another one."
              : "You can't add computers to that server. Choose another one.",
          'grant_kind_unsupported': _unsupportedGrant,
        },
      ),
    });
  });

  void reset({bool clearCode = true}) => setState(() {
    if (clearCode) input.clear();
    selected = null;
    review = null;
    failure.clear();
  });

  @override
  Widget build(BuildContext context) {
    final name = widget.client.user?.string('email') ?? '';
    final request = review;
    final grant = request?.grant;
    final done = approved;
    final approving = submitting == _Submission.approve;
    final denying = submitting == _Submission.deny;
    const codeLabel = 'Device code';
    final status = failure.message;
    return SecondFactorStepDialog(
      title: done == null
          ? (request == null
                ? deviceApprovalTitle
                : reviewTitle(context, grant))
          : (done ? approvedTitle(grant) : 'Device login denied'),
      busy: busy,
      actions: [
        if (done != null)
          secondFactorCommit(
            context,
            label: 'Done',
            onPressed: () => Navigator.of(context).pop(done),
          )
        else if (request == null) ...[
          secondFactorCancel(context, busy: busy),
          secondFactorCommit(
            context,
            key: const ValueKey('device-approval-check'),
            label: busy ? 'Checking…' : 'Continue',
            onPressed: manualDeviceCode(input.text) != null ? describe : null,
            busy: busy,
          ),
        ] else ...[
          if (!RaftInteraction.of(context).touch)
            secondFactorCommit(
              context,
              label: 'Enter a different code',
              onPressed: busy ? null : reset,
              variant: RaftButtonRecipeVariant.ghost,
            ),
          secondFactorCommit(
            context,
            key: const ValueKey('device-approval-deny'),
            label: denying ? 'Denying…' : 'Deny',
            onPressed: busy ? null : () => commit(false),
            busy: denying,
            variant: RaftButtonRecipeVariant.outline,
          ),
          if (grant == null || grant.choices.isNotEmpty)
            secondFactorCommit(
              context,
              key: const ValueKey('device-approval-confirm'),
              label: approving
                  ? approvalProgressLabel(grant)
                  : approveLabel(grant),
              onPressed: busy || (grant != null && selected == null)
                  ? null
                  : () => commit(true),
              busy: approving,
            ),
        ],
      ],
      children: [
        if (done == null && name.isNotEmpty)
          RaftDialogDescription.literal(
            raftFormat(context, 'Signed in as {name}', {'name': name}),
          ),
        if (done == null && status != null)
          secondFactorBanner(status, key: _failureBanner),
        if (done == false)
          const RaftDialogDescription(
            'Nothing was given access to your account.',
          )
        else if (done == true)
          const RaftDialogDescription(
            'Return to the device or program where you started this request.',
          )
        else if (done == null && request != null)
          ...reviewDetails(context, request),
        if (done == null && request == null)
          RaftField(
            label: codeLabel,
            child: RaftTextInput(
              key: const ValueKey('device-approval-code'),
              controller: input,
              semanticLabel: raftText(context, codeLabel),
              hintText: 'XXXX-XXXX',
              enabled: !busy,
              autocorrect: false,
              mono: true,
              upperCase: true,
              onChanged: (_) => setState(failure.clear),
              onSubmitted: (_) => describe(),
            ),
          ),
      ],
    );
  }

  List<Widget> reviewDetails(
    BuildContext context,
    ManualDeviceLoginRequest request,
  ) {
    final grant = request.grant;
    final n = grant == null ? request.program : grant.name;
    final factLabel = switch (grant?.kind) {
      null => 'Program',
      DeviceLoginGrantKind.agentKey => 'Requested by',
      _ => 'Computer',
    };
    return [
      RaftBanner(
        description: warning(grant),
        descriptionBuilder: grant?.registrantMoves == true
            ? (style) => Text(
                '${raftText(context, warning(grant))}\n\n${raftText(context, _registrantMoves)}',
                style: style,
              )
            : null,
        glyph: RaftGlyph.triangleAlert,
        live: false,
      ),
      RaftField(
        label: 'Code',
        labelAction: RaftInteraction.of(context).touch
            ? RaftTextLink(
                label: raftText(context, 'Enter a different code'),
                onPressed: busy ? null : reset,
              )
            : null,
        child: Text(
          request.code,
          style: RaftTokens.of(context)
              .scale(RaftTypeScale.control, mono: true),
        ),
      ),
      RaftField(
        label: factLabel,
        hint: grant == null
            ? 'The program sends this name itself. Whoever started this login can set it to anything.'
            : 'The computer sends its name and details itself. Whoever started this login can set them to anything.',
        child: Text(
          [
            if (n == null)
              raftText(context, 'Not given')
            else
              '“\u2068$n\u2069”',
            ?grant?.machine,
          ].join(' · '),
        ),
      ),
      RaftField(
        label: 'Started at',
        child: Text(
          secondFactorDateTime(context, widget.client, request.started),
        ),
      ),
      RaftField(
        label: raftTextKeyed(
          context,
          'From',
          'pages.deviceLogin.fromLabel',
          simplifiedChinese: '来自',
        ),
        translateLabel: false,
        child: Text(request.from ?? raftText(context, "Can't be determined")),
      ),
      if (grant != null) ...grantChoices(grant),
    ];
  }

  List<Widget> grantChoices(DeviceLoginGrant grant) {
    if (grant.choices.isEmpty) {
      return [
        secondFactorBanner(
          noChoices(grant),
          status: RaftBannerRecipeStatus.info,
          live: false,
        ),
      ];
    }
    final label = grant.kind == DeviceLoginGrantKind.agentKey
        ? 'Agent'
        : 'Server';
    return [
      RaftField(
        label: label,
        child: RaftRadioGroup<String>(
          semanticLabel: raftText(context, label),
          value: selected,
          onChanged: busy
              ? null
              : (value) => setState(() {
                  selected = value;
                  failure.clear();
                }),
          children: [
            for (final choice in grant.choices)
              RaftRadioGroupItem<String>(
                key: ValueKey(choice.id),
                value: choice.id,
                minHeight: RaftMetrics.buttonMd,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(choice.name),
                    RaftDialogDescription.literal(
                      choice.detail,
                      mono:
                          grant.kind == DeviceLoginGrantKind.attach ||
                          grant.kind == DeviceLoginGrantKind.migrate,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ];
  }
}

String reviewTitle(BuildContext context, DeviceLoginGrant? grant) {
  final name = grant?.name;
  final choice = grant?.choices.firstOrNull;
  final template = switch (grant?.kind) {
    null => 'Is this login yours?',
    DeviceLoginGrantKind.agentKey =>
      name == null
          ? 'Give this program a key for an agent'
          : 'Give “{name}” a key for an agent',
    DeviceLoginGrantKind.attach =>
      name == null
          ? 'Add this computer to a server'
          : 'Add “{name}” to a server',
    DeviceLoginGrantKind.migrate =>
      name == null
          ? 'Move this computer to Raft Computer'
          : 'Move “{name}” to Raft Computer',
    DeviceLoginGrantKind.handover =>
      choice == null
          ? "This Computer isn't being handed over to you"
          : 'Hand over {computer} on {server} to you',
  };
  return raftFormat(context, template, {
    'name': name == null ? '' : '\u2068$name\u2069',
    'computer': choice?.detail ?? '',
    'server': choice?.name ?? '',
  });
}

String warning(DeviceLoginGrant? grant) => switch (grant?.kind) {
  null => 'Approve only if you started this login yourself in the last few minutes. If someone sent you this code or a link to this page, or asked you to approve it, deny it: approving lets them use your account.',
  DeviceLoginGrantKind.attach => 'Approve only if you started this yourself on that computer in the last few minutes. If someone sent you this code or a link to this page, or asked you to approve it, deny it: approving adds their computer to the server you pick.',
  DeviceLoginGrantKind.agentKey => 'Approve only if you started this yourself in the last few minutes. If someone sent you this code or a link to this page, or asked you to approve it, deny it: approving gives them a key to act as the agent you pick.',
  DeviceLoginGrantKind.migrate => "Approve only if you started this yourself on that computer in the last few minutes. If someone sent you this code or a link to this page, or asked you to approve it, deny it: approving lets their computer take over an old Raft connection on the server you pick, yours or another member's.",
  DeviceLoginGrantKind.handover => 'Approve only if you ran this yourself on that machine in the last few minutes. This Computer is then attached by you. Its Claude and Codex sign-ins stay those of whoever signed in there until you switch them to your own.',
};

String noChoices(DeviceLoginGrant grant) => switch (grant.kind) {
  DeviceLoginGrantKind.handover => 'Only the person this Computer is being handed over to can approve this, with their own account. You can still deny it.',
  DeviceLoginGrantKind.agentKey => "There's no agent you can give a key to. Keys are for agents that run outside Raft, on a server where you may manage that agent's keys. Ask a server owner or admin, then start this login again. You can still deny it.",
  _ => "You can't add computers to any of your servers. Ask a server owner or admin for permission to add computers, then start this login again. You can still deny it.",
};

String approvedTitle(DeviceLoginGrant? grant) => switch (grant?.kind) {
  null => 'Device login approved',
  DeviceLoginGrantKind.agentKey => 'Key approved',
  DeviceLoginGrantKind.attach => 'Computer approved',
  DeviceLoginGrantKind.migrate => 'Move approved',
  DeviceLoginGrantKind.handover => 'Handover approved',
};

String approveLabel(DeviceLoginGrant? grant) => switch (grant?.kind) {
  null => deviceApprovalTitle,
  DeviceLoginGrantKind.agentKey => 'Give key',
  DeviceLoginGrantKind.attach => 'Add to server',
  DeviceLoginGrantKind.migrate => 'Move it over',
  DeviceLoginGrantKind.handover => 'Take it over',
};

String approvalProgressLabel(DeviceLoginGrant? grant) => switch (grant?.kind) {
  DeviceLoginGrantKind.agentKey => 'Giving key…',
  DeviceLoginGrantKind.attach => 'Adding…',
  _ => 'Approving…',
};
