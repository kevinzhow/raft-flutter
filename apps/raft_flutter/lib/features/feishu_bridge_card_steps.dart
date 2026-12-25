// Web v1.71.2 the Feishu card's steps and parts (components/settings/
// FeishuBridgeCardSteps.tsx): the checklist, the credential forms (write-only:
// emptied on submit), the callback URL, the connection's details and the
// Replace credentials form. The card (feishu_bridge_card.dart) composes them.

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/feishu_bridge_provisioning.dart';
import '../data/feishu_bridge_setup.dart';

class FeishuBridgeStepSection extends StatelessWidget {
  const FeishuBridgeStepSection({
    super.key,
    required this.title,
    required this.children,
    this.testId,
  });

  final String title;
  final List<Widget> children;
  final String? testId;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return KeyedSubtree(
      key: testId == null ? null : ValueKey(testId),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const RaftSeparator(),
          Padding(
            padding: const EdgeInsets.only(top: RaftSpace.x4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: RaftSpace.x3,
              children: [
                Text(
                  raftText(context, title),
                  style: t.scale(
                    RaftTypeScale.subhead,
                    weight: FontWeight.w600,
                    color: t.strong,
                  ),
                ),
                ...children,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class FeishuBridgeCodeList extends StatelessWidget {
  const FeishuBridgeCodeList({
    super.key,
    required this.items,
    required this.label,
  });

  final List<String> items;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Semantics(
      label: raftText(context, label),
      child: Padding(
        padding: const EdgeInsets.only(top: RaftSpace.x1),
        child: Wrap(
          spacing: RaftSpace.x1_5,
          runSpacing: RaftSpace.x1_5,
          children: [
            for (final item in items)
              Text(
                item,
                style: t.scale(
                  RaftTypeScale.monoMeta,
                  mono: true,
                  color: t.strong,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Step 1: the checklist, the same as the one in design 8.4.
class FeishuBridgeBuildAppStep extends StatelessWidget {
  const FeishuBridgeBuildAppStep({super.key, required this.onContinue});

  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final body = t.scale(RaftTypeScale.callout, color: t.strong);
    final note = t.scale(RaftTypeScale.footnote, color: t.muted);

    Widget numbered(int index, List<Widget> content) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$index.', style: body),
        const SizedBox(width: RaftSpace.x2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x1,
            children: content,
          ),
        ),
      ],
    );

    return FeishuBridgeStepSection(
      title: 'Create the app in Feishu',
      testId: 'feishu-bridge-step-build',
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: RaftSpace.x2,
          children: [
            numbered(1, [
              Text(
                raftText(
                  context,
                  'In the Feishu developer console, create a custom app for your organization and turn on its bot.',
                ),
                style: body,
              ),
            ]),
            numbered(2, [
              Text(
                raftText(
                  context,
                  'Add these permissions. im:message.group_msg needs approval from your Feishu admin.',
                ),
                style: body,
              ),
              FeishuBridgeCodeList(
                items: feishuBridgeRequiredScopes,
                label: raftText(context, 'Permissions'),
              ),
              Text(
                raftText(
                  context,
                  'im:message:readonly lets Raft download the images and files in messages the bot receives, and receive recall events. Raft does not use it to read chat history.',
                ),
                key: const ValueKey('feishu-bridge-read-scope'),
                style: note,
              ),
            ]),
            numbered(3, [
              Text(
                raftText(
                  context,
                  "Under Events and callbacks, choose to send events to the developer's server, then subscribe to these events:",
                ),
                style: body,
              ),
              FeishuBridgeCodeList(
                items: feishuBridgeRequiredEvents,
                label: raftText(context, 'Events'),
              ),
            ]),
            numbered(4, [
              Text(
                raftText(
                  context,
                  'Under Encryption strategy, generate an Encrypt Key and a Verification Token.',
                ),
                style: body,
              ),
            ]),
            numbered(5, [
              Text(
                raftText(
                  context,
                  'Make the app available to the people in your groups, then publish a version and approve it.',
                ),
                style: body,
              ),
            ]),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: RaftButton(
            key: const ValueKey('feishu-bridge-build-continue'),
            label: raftText(context, 'Continue'),
            uiVariant: RaftButtonVariant.accent,
            uiSize: RaftButtonSize.md,
            onPressed: onContinue,
          ),
        ),
      ],
    );
  }
}

/// What Raft keeps from Feishu (design 6.4), opened from the notice under the
/// connect button.
class FeishuBridgeDataFacts extends StatelessWidget {
  const FeishuBridgeDataFacts({super.key});

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style = t.scale(RaftTypeScale.footnote, color: t.strong);
    return Column(
      key: const ValueKey('feishu-bridge-data-facts'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x1,
      children: [
        for (final id in const [
          'Messages from paired groups become messages in their Raft channels and are kept like any other message.',
          "Raft keeps the Feishu names and IDs it reads from paired groups' member lists, including people who haven't posted.",
          'The App Secret, Encrypt Key and Verification Token are stored encrypted, never shown again, and deleted when you disconnect.',
          "Raft doesn't store messages from groups that aren't paired, your contacts, avatars or files.",
        ])
          Text('• ${raftText(context, id)}', style: style),
      ],
    );
  }
}

class _SecretInput extends StatelessWidget {
  const _SecretInput({
    required this.controller,
    required this.keyName,
    required this.onChanged,
    this.placeholder,
    this.invalid = false,
    this.disabled = false,
    this.focusNode,
  });

  final TextEditingController controller;
  final String keyName;
  final ValueChanged<String> onChanged;
  final String? placeholder;
  final bool invalid, disabled;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) => RaftTextInput(
    key: ValueKey(keyName),
    fieldKey: ValueKey('$keyName-field'),
    controller: controller,
    focusNode: focusNode,
    hintText: placeholder,
    obscureText: true,
    autocorrect: false,
    enabled: !disabled,
    invalid: invalid,
    onChanged: onChanged,
  );
}

/// Step 2: the four credentials, then POST provisioning/credentials.
class FeishuBridgeConnectStep extends StatefulWidget {
  const FeishuBridgeConnectStep({
    super.key,
    required this.busy,
    required this.blocked,
    required this.onBack,
    required this.onConnect,
  });

  final bool busy;

  /// Waiting out a 429: the button stays off until then.
  final bool blocked;
  final VoidCallback onBack;
  final Future<bool> Function({
    required String appId,
    required String appSecret,
    required String encryptKey,
    required String verificationToken,
  })
  onConnect;

  @override
  State<FeishuBridgeConnectStep> createState() =>
      _FeishuBridgeConnectStepState();
}

class _FeishuBridgeConnectStepState extends State<FeishuBridgeConnectStep> {
  final _appId = TextEditingController();
  final _appSecret = TextEditingController();
  final _encryptKey = TextEditingController();
  final _verificationToken = TextEditingController();
  FeishuBridgeFieldErrors _errors = noFeishuBridgeFieldErrors;
  bool _factsOpen = false;

  @override
  void dispose() {
    _appId.dispose();
    _appSecret.dispose();
    _encryptKey.dispose();
    _verificationToken.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.blocked) return;
    final fields = FeishuBridgeCredentialFields(
      appId: _appId.text.trim(),
      appSecret: _appSecret.text,
      encryptKey: _encryptKey.text,
      verificationToken: _verificationToken.text,
    );
    final found = feishuBridgeConnectErrors(fields);
    setState(() => _errors = found);
    if (hasFeishuBridgeErrors(found)) return;
    // Write-only: the secrets leave the inputs the moment they are sent,
    // whatever the answer.
    _appSecret.clear();
    _encryptKey.clear();
    _verificationToken.clear();
    widget.onConnect(
      appId: fields.appId,
      appSecret: fields.appSecret,
      encryptKey: fields.encryptKey,
      verificationToken: fields.verificationToken,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final caption = t.scale(RaftTypeScale.caption, color: t.muted);
    String? error(String? key) => key == null ? null : raftText(context, key);
    return FeishuBridgeStepSection(
      title: "Enter the app's credentials",
      testId: 'feishu-bridge-step-credentials',
      children: [
        RaftField(
          key: const ValueKey('feishu-bridge-app-id'),
          label: 'App ID',
          compact: true,
          error: error(_errors.appId),
          child: RaftTextInput(
            controller: _appId,
            hintText: 'cli_…',
            autocorrect: false,
            enabled: !widget.busy,
            invalid: _errors.appId != null,
            onChanged: (_) => setState(() {}),
          ),
        ),
        RaftField(
          label: 'App Secret',
          compact: true,
          error: error(_errors.appSecret),
          child: _SecretInput(
            controller: _appSecret,
            keyName: 'feishu-bridge-app-secret',
            onChanged: (_) => setState(() {}),
            invalid: _errors.appSecret != null,
            disabled: widget.busy,
          ),
        ),
        RaftField(
          label: 'Encrypt Key',
          compact: true,
          error: error(_errors.encryptKey),
          child: _SecretInput(
            controller: _encryptKey,
            keyName: 'feishu-bridge-encrypt-key',
            onChanged: (_) => setState(() {}),
            invalid: _errors.encryptKey != null,
            disabled: widget.busy,
          ),
        ),
        RaftField(
          label: 'Verification Token',
          compact: true,
          error: error(_errors.verificationToken),
          child: _SecretInput(
            controller: _verificationToken,
            keyName: 'feishu-bridge-verification-token',
            onChanged: (_) => setState(() {}),
            invalid: _errors.verificationToken != null,
            disabled: widget.busy,
          ),
        ),
        Wrap(
          spacing: RaftSpace.x2,
          runSpacing: RaftSpace.x2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            RaftButton(
              key: const ValueKey('feishu-bridge-connect-submit'),
              label: raftText(context, 'Connect Feishu'),
              loadingLabel: raftText(context, 'Connecting…'),
              busy: widget.busy,
              uiVariant: RaftButtonVariant.accent,
              uiSize: RaftButtonSize.md,
              onPressed: widget.blocked ? null : _submit,
            ),
            RaftButton(
              key: const ValueKey('feishu-bridge-connect-back'),
              label: raftText(context, 'Back'),
              uiVariant: RaftButtonVariant.ghost,
              uiSize: RaftButtonSize.md,
              onPressed: widget.busy ? null : widget.onBack,
            ),
          ],
        ),
        Text.rich(
          TextSpan(
            style: caption,
            children: [
              TextSpan(
                text: raftText(
                  context,
                  'Messages in paired Feishu groups are copied to Raft, and messages in their Raft channels are sent to Feishu.',
                ),
              ),
              const TextSpan(text: ' '),
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: RaftTextLink(
                  key: const ValueKey('feishu-bridge-data-link'),
                  label: raftText(context, 'What Raft stores'),
                  variant: RaftTextLinkVariant.strong,
                  onPressed: () => setState(() => _factsOpen = !_factsOpen),
                ),
              ),
            ],
          ),
          key: const ValueKey('feishu-bridge-data-notice'),
        ),
        if (_factsOpen) const FeishuBridgeDataFacts(),
      ],
    );
  }
}

/// Step 3: the callback URL to paste into Feishu, checked until Feishu has
/// verified it.
class FeishuBridgeCallbackStep extends StatelessWidget {
  const FeishuBridgeCallbackStep({
    super.key,
    required this.connection,
    required this.checking,
    required this.onRecheck,
  });

  final FeishuBridgeConnection connection;
  final bool checking;
  final VoidCallback onRecheck;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final url = connection.callbackUrl;
    return FeishuBridgeStepSection(
      title: 'Add the callback URL in Feishu',
      testId: 'feishu-bridge-step-callback',
      children: [
        Text(
          raftText(
            context,
            'In the Feishu developer console, under Events and callbacks, paste this URL as the request URL and save. Feishu checks it right away.',
          ),
          style: t.scale(RaftTypeScale.callout, color: t.strong),
        ),
        if (url != null)
          RaftCopyableCode(
            url,
            copyLabel: raftText(context, 'Copy callback URL'),
            codeKey: const ValueKey('feishu-bridge-callback-url'),
          ),
        Wrap(
          spacing: RaftSpace.x3,
          runSpacing: RaftSpace.x2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const RaftSpinner(size: 16),
            Text(
              raftText(
                context,
                'Waiting for Feishu to verify the callback URL…',
              ),
              key: const ValueKey('feishu-bridge-callback-waiting'),
              style: t.scale(RaftTypeScale.callout, color: t.strong),
            ),
            RaftButton(
              key: const ValueKey('feishu-bridge-callback-recheck'),
              label: raftText(context, 'Check again'),
              loadingLabel: raftText(context, 'Checking…'),
              busy: checking,
              uiVariant: RaftButtonVariant.outline,
              uiSize: RaftButtonSize.md,
              onPressed: onRecheck,
            ),
          ],
        ),
      ],
    );
  }
}

/// The connection: company, App ID, each credential's state (managers), the
/// callback's verification.
class FeishuBridgeConnectionDetails extends StatelessWidget {
  const FeishuBridgeConnectionDetails({
    super.key,
    required this.connection,
    required this.managing,
  });

  final FeishuBridgeConnection connection;
  final bool managing;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final term = t.scale(RaftTypeScale.footnote, color: t.muted);
    final detail = t.scale(RaftTypeScale.callout, color: t.strong);
    final locale = Localizations.localeOf(context).toLanguageTag();
    String updated(String? iso) {
      final at = DateTime.tryParse(iso ?? '')?.toLocal();
      if (at == null) return raftText(context, 'Set');
      return raftFormat(context, 'Set · Updated {date}', {
        'date': DateFormat.MMMd(locale).format(at),
      });
    }

    Widget item(String label, Widget value, {Key? valueKey}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: RaftSpace.x1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: Text(raftText(context, label), style: term)),
          const SizedBox(width: RaftSpace.x3),
          Expanded(
            flex: 3,
            child: KeyedSubtree(key: valueKey, child: value),
          ),
        ],
      ),
    );

    return Column(
      key: const ValueKey('feishu-bridge-connection'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const RaftSeparator(),
        Padding(
          padding: const EdgeInsets.only(top: RaftSpace.x4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              item(
                'Organization',
                Text(
                  connection.tenantName == null
                      ? raftText(context, 'Unknown')
                      : connection.tenantName!,
                  style: detail,
                ),
              ),
              item('App ID', Text(connection.appId, style: detail)),
              if (managing)
                for (final credential in connection.credentials)
                  item(
                    feishuBridgeCredentialLabels[credential.purpose] ?? '',
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: RaftSpace.half,
                      children: [
                        Text(
                          !credential.set
                              ? raftText(context, 'Not set')
                              : updated(credential.updatedAt),
                          style: detail,
                        ),
                        if (credential.awaitingVerification)
                          Text(
                            raftText(context, 'Waiting for Feishu to confirm'),
                            style: t.scale(
                              RaftTypeScale.footnote,
                              color: t.strong,
                            ),
                          ),
                      ],
                    ),
                    valueKey: ValueKey(
                      'feishu-bridge-credential-${credential.purpose}',
                    ),
                  ),
              if (managing && connection.callbackVerifiedAt != null)
                item(
                  'Callback URL',
                  Text(raftText(context, 'Verified'), style: detail),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Replace any of the three credentials; an empty field keeps the stored one
/// (design 1.2).
class FeishuBridgeReplaceCredentials extends StatefulWidget {
  const FeishuBridgeReplaceCredentials({
    super.key,
    required this.busy,
    required this.blocked,
    required this.onCancel,
    required this.onReplace,
  });

  final bool busy, blocked;
  final VoidCallback onCancel;
  final Future<bool> Function({
    required String appSecret,
    required String encryptKey,
    required String verificationToken,
  })
  onReplace;

  @override
  State<FeishuBridgeReplaceCredentials> createState() =>
      _FeishuBridgeReplaceCredentialsState();
}

class _FeishuBridgeReplaceCredentialsState
    extends State<FeishuBridgeReplaceCredentials> {
  final _appSecret = TextEditingController();
  final _encryptKey = TextEditingController();
  final _verificationToken = TextEditingController();
  final _firstFocus = FocusNode();
  FeishuBridgeFieldErrors _errors = noFeishuBridgeFieldErrors;
  bool _none = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _firstFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _appSecret.dispose();
    _encryptKey.dispose();
    _verificationToken.dispose();
    _firstFocus.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.blocked) return;
    final found = feishuBridgeReplaceErrors(
      appSecret: _appSecret.text,
      encryptKey: _encryptKey.text,
      verificationToken: _verificationToken.text,
    );
    setState(() {
      _errors = found.errors;
      _none = found.none;
    });
    if (found.none || hasFeishuBridgeErrors(found.errors)) return;
    final replacement = (
      appSecret: _appSecret.text,
      encryptKey: _encryptKey.text,
      verificationToken: _verificationToken.text,
    );
    _appSecret.clear();
    _encryptKey.clear();
    _verificationToken.clear();
    widget.onReplace(
      appSecret: replacement.appSecret,
      encryptKey: replacement.encryptKey,
      verificationToken: replacement.verificationToken,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final keep = raftText(context, 'Set. Leave empty to keep it');
    String? error(String? key) => key == null ? null : raftText(context, key);
    return FeishuBridgeStepSection(
      title: 'Replace credentials',
      testId: 'feishu-bridge-replace',
      children: [
        RaftField(
          label: 'App Secret',
          compact: true,
          error: error(_errors.appSecret),
          child: _SecretInput(
            controller: _appSecret,
            keyName: 'feishu-bridge-replace-app-secret',
            placeholder: keep,
            onChanged: (_) => setState(() {}),
            invalid: _errors.appSecret != null,
            disabled: widget.busy,
            focusNode: _firstFocus,
          ),
        ),
        RaftField(
          label: 'Encrypt Key',
          compact: true,
          error: error(_errors.encryptKey),
          child: _SecretInput(
            controller: _encryptKey,
            keyName: 'feishu-bridge-replace-encrypt-key',
            placeholder: keep,
            onChanged: (_) => setState(() {}),
            invalid: _errors.encryptKey != null,
            disabled: widget.busy,
          ),
        ),
        RaftField(
          label: 'Verification Token',
          compact: true,
          error: error(_errors.verificationToken),
          child: _SecretInput(
            controller: _verificationToken,
            keyName: 'feishu-bridge-replace-verification-token',
            placeholder: keep,
            onChanged: (_) => setState(() {}),
            invalid: _errors.verificationToken != null,
            disabled: widget.busy,
          ),
        ),
        if (_none)
          Text(
            raftText(context, 'Fill in at least one credential to replace.'),
            key: const ValueKey('feishu-bridge-replace-none'),
            style: t.scale(
              RaftTypeScale.footnote,
              color: t.colors['foreground-danger'] ?? t.strong,
            ),
          ),
        Text(
          raftText(
            context,
            'Change them in Feishu and here within a few minutes. Until both match, Feishu messages reach Raft late.',
          ),
          style: t.scale(RaftTypeScale.caption, color: t.muted),
        ),
        Wrap(
          spacing: RaftSpace.x2,
          runSpacing: RaftSpace.x2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            RaftButton(
              key: const ValueKey('feishu-bridge-replace-submit'),
              label: raftText(context, 'Replace credentials'),
              loadingLabel: raftText(context, 'Replacing…'),
              busy: widget.busy,
              uiVariant: RaftButtonVariant.accent,
              uiSize: RaftButtonSize.md,
              onPressed: widget.blocked ? null : _submit,
            ),
            RaftButton(
              key: const ValueKey('feishu-bridge-replace-cancel'),
              label: raftText(context, 'Cancel'),
              uiVariant: RaftButtonVariant.ghost,
              uiSize: RaftButtonSize.md,
              onPressed: widget.busy ? null : widget.onCancel,
            ),
          ],
        ),
      ],
    );
  }
}

/// The card's Disconnect button: opens the confirmation that says what
/// happens (design 1.3).
class FeishuBridgeDisconnectButton extends StatelessWidget {
  const FeishuBridgeDisconnectButton({
    super.key,
    required this.busy,
    required this.onOpen,
  });

  final bool busy;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => RaftButton(
    key: const ValueKey('feishu-bridge-disconnect'),
    label: raftText(context, 'Disconnect Feishu'),
    uiVariant: RaftButtonVariant.outline,
    uiSize: RaftButtonSize.md,
    onPressed: busy ? null : onOpen,
  );
}
