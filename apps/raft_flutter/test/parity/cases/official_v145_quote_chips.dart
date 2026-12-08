// Web v1.45.0's official composer quote cases (checklist W45-15-08):
//   components.thread.composer.quote-chips.desktop
//   components.thread.composer.quote-chips.phone
//
// React (packages/web/visual-testing/QuoteChipsCases.tsx) mounts MessageInput
// for channel #design with a draft holding three quotes (one at the top, two
// stacked between paragraphs), the quoted messages in the channel store, a
// `p-2` box 720 wide (desktop) or 374 wide (phone, 390 viewport) and no
// `showTaskButton`. Flutter mounts RaftComposer with the props RaftChatView
// passes a joined channel (structuredQuotes, the draft as initialDraft, and a
// quoteSender that resolves each chip's author, avatar and excerpt flag the
// way chat_view.dart `quoteSender` does over the loaded timeline). The
// fixture strings are QuoteChipsCases.tsx's QUOTED and DRAFT.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/composer_quote_source.dart';
import 'package:raft_flutter/features/external_sender.dart';
import 'package:raft_flutter/features/sender_avatar_projection.dart';
import 'package:raft_flutter/features/pending_mention_actions.dart';
import 'package:raft_ui/quote_content.dart';
import 'package:raft_ui/raft_ui.dart';

import '../../fallback_text_style.dart';
import '../parity_harness.dart';
import 'thread_composer/fake_workspace.dart';

/// QuoteChipsCases.tsx QUOTED.
const _quoted = [
  (
    messageId: 'c1d2e3f4-1111-4222-8333-1234567890ab',
    senderType: 'agent',
    senderId: 'agent-cindy',
    senderName: 'Cindy',
    content:
        "The new part is the third section at the bottom, Members' accounts. "
        'It lists every account an agent has used and when.',
    excerpt:
        "The new part is the third section at the bottom, Members' accounts. "
        'It lists every account an agent has used and when.',
    createdAt: '2026-11-20T10:42:00.000Z',
  ),
  (
    messageId: 'a7b8c9d0-2222-4333-8444-1234567890cd',
    senderType: 'user',
    senderId: 'visual-user',
    senderName: 'artin',
    content:
        'From the admin side: an admin can revoke one account without '
        'removing the member, which is what support asked for twice last '
        'month.',
    excerpt: 'an admin can revoke one account without removing the member',
    createdAt: '2026-11-20T10:47:00.000Z',
  ),
  (
    messageId: 'e5f6a7b8-3333-4444-8555-1234567890ef',
    senderType: 'agent',
    senderId: 'agent-product-ux',
    senderName: 'Product UX Designer',
    content:
        'One caveat on the table: last used is per computer, not per agent, '
        'so two agents on one computer share it.',
    excerpt: 'last used is per computer, not per agent',
    createdAt: '2026-11-20T10:51:00.000Z',
  ),
];

String _quoteMarkdown(int index) {
  final q = _quoted[index];
  return '> ${q.excerpt}\n> msg=${q.messageId.substring(0, 8)}';
}

/// QuoteChipsCases.tsx DRAFT.
final _draft = [
  _quoteMarkdown(0),
  '',
  'Agree it belongs in Members, not in Settings.',
  '',
  _quoteMarkdown(1),
  '',
  _quoteMarkdown(2),
  '',
  'Both of these point at the same gap: we never show which computer an '
      'agent last ran on. Can we add that column before this ships?',
].join('\n');

ParityCase _composerCase({required double width, required bool desktop}) =>
    ParityCase(
      // The 1280 viewport declares no pointer, so the React provider keeps
      // the Playwright project's 3x (its capture metadata: devicePixelRatio 3).
      referenceDensity: desktop ? 3 : null,
      widgets: const [
        'raft_ui:RaftComposer',
        'raft_ui:RaftComposerQuoteChip',
        'raft_flutter:findQuoteSource',
        'raft_flutter:projectSenderAvatar',
      ],
      notes:
          'RaftComposer with structuredQuotes and the QuoteChipsCases.tsx '
          'draft; the quoted messages resolve each chip like RaftChatView '
          'quoteSender. No task toggle: the React case passes MessageInput no '
          'showTaskButton.${desktop ? ' Desktop is a pointer host (Playwright '
                    'mouse at 1280).' : ''}',
      build: (ctx) {
        final host = _QuoteComposerHost(
          fixture: ParityThreadFixture(ctx.fixtureData),
        );
        return Material(
          type: MaterialType.transparency,
          child: Align(
            alignment: Alignment.topLeft,
            child: Padding(
              // React `<main className="p-2">`.
              padding: const EdgeInsets.all(8),
              child: ctx.target(
                SizedBox(
                  width: width,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: desktop
                        ? RaftInteractionScope(
                            interaction: RaftInteraction.pointerMode,
                            child: host,
                          )
                        : host,
                  ),
                ),
              ),
            ),
          ),
        );
      },
      interact: (tester, ctx) async {
        await tester.pump();
        expect(find.byType(RaftComposerQuoteChip), findsNWidgets(3));
        for (final author in const ['Cindy', 'artin', 'Product UX Designer']) {
          expect(
            find.descendant(
              of: find.byType(RaftComposerQuoteChip),
              matching: find.text(author),
            ),
            findsOneWidget,
          );
        }
        expectNoFallbackTextStyle(ctx.id);
      },
    );

/// RaftComposer with the props RaftChatView passes a joined channel's
/// composer, over the #design channel that holds the quoted messages.
class _QuoteComposerHost extends StatefulWidget {
  const _QuoteComposerHost({required this.fixture});
  final ParityThreadFixture fixture;
  @override
  State<_QuoteComposerHost> createState() => _QuoteComposerHostState();
}

class _QuoteComposerHostState extends State<_QuoteComposerHost> {
  late final WorkspaceController w = widget.fixture.composerWorkspace();
  late final List<RaftMessage> timeline = [
    for (final q in _quoted)
      RaftMessage({
        'id': q.messageId,
        'channelId': widget.fixture.composerChannelId,
        'serverId': widget.fixture.server['id'],
        'senderType': q.senderType,
        'senderId': q.senderId,
        'senderName': q.senderName,
        'content': q.content,
        'createdAt': q.createdAt,
      }),
  ];

  @override
  void dispose() {
    w.dispose();
    super.dispose();
  }

  /// chat_view.dart `quoteSender` / `senderAvatar(embedded: previewMini)`.
  ({String author, Widget avatar, bool partial})? quoteSender(
    String messageId,
    String excerpt,
  ) {
    final message = findQuoteSource(timeline, messageId);
    if (message == null) return null;
    final source = projectSenderAvatar(
      origin: w.client.origin,
      senderId: message.string('senderId'),
      senderType: message.string('senderType'),
      agents: [
        for (final a in widget.fixture.serverAgents)
          Map<String, dynamic>.from(a as Map),
      ],
      members: [
        for (final m in widget.fixture.serverMembers)
          Map<String, dynamic>.from(m as Map),
      ],
      currentUser: w.client.user?.json,
    );
    final agent = source.kind == 'agent';
    const avatarContext = RaftMountedAvatarContext.previewMini;
    return (
      author: messageSenderName(context, message),
      partial: raftQuoteIsExcerpt(message.content, excerpt),
      avatar: RaftAvatar(
        name: message.author,
        kind: agent ? RaftAvatarKind.agent : RaftAvatarKind.human,
        content: RaftAvatarContent(
          name: message.author,
          kind: agent
              ? RaftAvatarContentKind.agent
              : RaftAvatarContentKind.human,
          uploadedUrl: source.uploadedUrl,
          pixelKey: source.pixelKey,
          fallback: RaftMountedAvatarFallback(
            avatarContext: avatarContext,
            initials: message.author,
            identity: agent
                ? RaftMountedAvatarIdentity.agent
                : RaftMountedAvatarIdentity.human,
          ),
        ),
        mountedContext: avatarContext,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => RaftComposer(
    structuredQuotes: true,
    quoteSender: quoteSender,
    initialDraft: _draft,
    accessoryRow: raftComposerAccessory(context, w),
    onAttach: () {},
    onImagePick: () {},
    // QuoteChipsCase passes MessageInput placeholder "Message #design".
    hint: 'Message #design',
    onSendWithMentions: (_, _) async => true,
    onForceTaskSendWithMentions: (_, _) async => true,
    onSend: (_) async => true,
  );
}

final Map<String, ParityCase> v145QuoteComposerCases = {
  'components.thread.composer.quote-chips.desktop': _composerCase(
    width: 720,
    desktop: true,
  ),
  'components.thread.composer.quote-chips.phone': _composerCase(
    width: 374,
    desktop: false,
  ),
};
