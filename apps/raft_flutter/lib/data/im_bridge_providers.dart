// Web v1.71.2 IM bridge provider definitions and capability tables
// (features/settings/im-bridges/imBridgeProviderDefinitions.ts and
// packages/shared/src/imBridges.ts): what a page says about a provider that
// the server does not — its name, how it connects, what its conversations are
// called — and the three "What syncs" rows the API's capabilities don't carry.

/// A sync direction that doesn't exist for this provider (a card from the IM)
/// shows "—", not "Doesn't sync".
typedef ImBridgeDirectionFact = bool?;

class ImBridgeDirections {
  const ImBridgeDirections({required this.toIm, required this.fromIm});
  final ImBridgeDirectionFact toIm, fromIm;
}

class ImBridgeProviderDefinition {
  const ImBridgeProviderDefinition({
    required this.id,
    required this.name,
    required this.howToConnect,
    required this.duration,
    required this.continueLabel,
    required this.conversationNoun,
    required this.conversationField,
    required this.searchConversations,
    required this.text,
    required this.cardUpdates,
    required this.senderAvatars,
  });

  final String id;
  final String name;
  final String howToConnect, duration, continueLabel;
  final String conversationNoun, conversationField, searchConversations;
  final ImBridgeDirections text, cardUpdates, senderAvatars;
}

/// In display order (the chooser, and connections of equal standing).
const imBridgeProviderDefinitions = <ImBridgeProviderDefinition>[
  ImBridgeProviderDefinition(
    id: 'slack',
    name: 'Slack',
    howToConnect: 'Authorize in Slack',
    duration: 'about 1 minute',
    continueLabel: 'Continue to Slack',
    conversationNoun: 'channel',
    conversationField: 'Slack channel',
    searchConversations: 'Search Slack channels',
    text: ImBridgeDirections(toIm: true, fromIm: true),
    // A Raft card's later edits reach its text copy in Slack (chat.update);
    // a card from Slack isn't a thing Raft reads.
    cardUpdates: ImBridgeDirections(toIm: true, fromIm: null),
    senderAvatars: ImBridgeDirections(toIm: true, fromIm: true),
  ),
  ImBridgeProviderDefinition(
    id: 'feishu',
    name: 'Feishu',
    howToConnect: 'Create an app on the Feishu Open Platform',
    duration: 'about 10 minutes',
    continueLabel: 'Continue',
    conversationNoun: 'group',
    conversationField: 'Feishu group',
    searchConversations: 'Search Feishu groups',
    text: ImBridgeDirections(toIm: true, fromIm: true),
    // Card updates and per-message avatars don't reach Feishu; Feishu
    // senders have no avatar in Raft yet.
    cardUpdates: ImBridgeDirections(toIm: false, fromIm: null),
    senderAvatars: ImBridgeDirections(toIm: false, fromIm: false),
  ),
];

ImBridgeProviderDefinition? imBridgeProviderDefinition(String id) =>
    imBridgeProviderDefinitions.where((d) => d.id == id).firstOrNull;

enum ImBridgeCapabilityRowKey {
  text,
  threads,
  mentions,
  files,
  reactions,
  edits,
  deletes,
  cardUpdates,
  senderAvatars,
}

/// The row labels in the "What syncs" table (`settings.imBridges.syncs.*`).
const imBridgeCapabilityRowLabels = <ImBridgeCapabilityRowKey, String>{
  ImBridgeCapabilityRowKey.text: 'Text and formatting',
  ImBridgeCapabilityRowKey.threads: 'Thread replies',
  ImBridgeCapabilityRowKey.mentions: '@ mentions',
  ImBridgeCapabilityRowKey.files: 'Images and files',
  ImBridgeCapabilityRowKey.reactions: 'Reactions',
  ImBridgeCapabilityRowKey.edits: 'Edits',
  ImBridgeCapabilityRowKey.deletes: 'Deletions',
  ImBridgeCapabilityRowKey.cardUpdates: 'Card updates',
  ImBridgeCapabilityRowKey.senderAvatars: 'Sender avatars',
};

typedef ImBridgeCapabilityRow = ({
  ImBridgeCapabilityRowKey key,
  ImBridgeDirectionFact toIm,
  ImBridgeDirectionFact fromIm,
});

/// The API's six rows and the web's three, in the design's row order.
List<ImBridgeCapabilityRow> imBridgeCapabilityRows(
  ImBridgeProviderDefinition definition, {
  required ImBridgeDirectionFact Function(String key) apiToIm,
  required ImBridgeDirectionFact Function(String key) apiFromIm,
}) => [
  (
    key: ImBridgeCapabilityRowKey.text,
    toIm: definition.text.toIm,
    fromIm: definition.text.fromIm,
  ),
  for (final key in const [
    ('threads', ImBridgeCapabilityRowKey.threads),
    ('mentions', ImBridgeCapabilityRowKey.mentions),
    ('files', ImBridgeCapabilityRowKey.files),
    ('reactions', ImBridgeCapabilityRowKey.reactions),
    ('edits', ImBridgeCapabilityRowKey.edits),
    ('deletes', ImBridgeCapabilityRowKey.deletes),
  ])
    (key: key.$2, toIm: apiToIm(key.$1), fromIm: apiFromIm(key.$1)),
  (
    key: ImBridgeCapabilityRowKey.cardUpdates,
    toIm: definition.cardUpdates.toIm,
    fromIm: definition.cardUpdates.fromIm,
  ),
  (
    key: ImBridgeCapabilityRowKey.senderAvatars,
    toIm: definition.senderAvatars.toIm,
    fromIm: definition.senderAvatars.fromIm,
  ),
];
