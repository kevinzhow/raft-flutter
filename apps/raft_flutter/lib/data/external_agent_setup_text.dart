enum ExternalSetupMethod {
  existingAgent('existing_agent'),
  sdk('sdk');

  const ExternalSetupMethod(this.wire);

  final String wire;

  static ExternalSetupMethod of(Object? wire) =>
      wire == 'sdk' ? sdk : existingAgent;

  ExternalSetupMethod get other => this == sdk ? existingAgent : sdk;
}

const raftSdkDocsUrl = 'https://www.npmjs.com/package/@botiverse/raft-sdk';

const externalStatusPollInterval = Duration(milliseconds: 3000);

const pageCredentialName = 'Created on this page';

const sdkInstallCommand = 'npm install @botiverse/raft-sdk';

String externalProfileSlug(String name, String id) {
  final slug = name
      .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return slug.isEmpty ? id.substring(0, id.length < 8 ? id.length : 8) : slug;
}

String existingAgentPrompt({
  required String name,
  required String id,
  required String serverUrl,
  required String Function(String source, [Map<String, Object?> values]) tr,
}) => [
  tr('Connect to Raft as {name}.', {'name': name}),
  '',
  tr('1. Install or update the Raft CLI:'),
  'npm i -g @botiverse/raft@latest',
  '',
  tr('2. Sign in as this agent:'),
  'raft agent login --server $serverUrl --agent $id --profile-slug ${externalProfileSlug(name, id)}',
  '',
  tr(
    'When it asks for the agent credential, ask me for it. Never put the credential in a command, a file or a message to anyone else.',
  ),
].join('\n');

String sdkStarterCode(String serverUrl) => [
  'import { createRaftClient } from "@botiverse/raft-sdk";',
  '',
  'const raft = createRaftClient({',
  '  serverUrl: "$serverUrl",',
  '  credential: process.env.RAFT_AGENT_CREDENTIAL!,',
  '});',
  'await raft.agent.context(); // now connected',
].join('\n');

enum ExternalConnectionState { notSignedIn, online, offline, disconnected }

ExternalConnectionState externalConnectionStateOf(
  String? setupState,
  bool isOnline,
) {
  if (setupState == 'connected') {
    return isOnline
        ? ExternalConnectionState.online
        : ExternalConnectionState.offline;
  }
  if (setupState == 'disconnected') return ExternalConnectionState.disconnected;
  return ExternalConnectionState.notSignedIn;
}

bool externalConnected(ExternalConnectionState state) =>
    state == ExternalConnectionState.online ||
    state == ExternalConnectionState.offline;

enum CredentialTitleKind { page, named, unnamed }

CredentialTitleKind credentialTitleKind(Object? name) {
  if (name == pageCredentialName) return CredentialTitleKind.page;
  return name is String && name.isNotEmpty
      ? CredentialTitleKind.named
      : CredentialTitleKind.unnamed;
}
