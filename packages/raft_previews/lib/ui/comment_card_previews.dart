import 'package:flutter/material.dart';

import '../previews.dart';

import 'package:raft_ui/raft_ui.dart';

@RaftPreviews('Comment thread and private draft', size: Size(340, 230))
Widget commentCardPreview() => const SingleChildScrollView(
  primary: false,
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: RaftSpace.x3,
    children: [
      RaftCommentCard(
        active: true,
        children: [
          Text('Review Owner · 5 minutes ago'),
          Text('Check the heading.'),
          Text('Heading updated.'),
        ],
      ),
      RaftCommentCard(
        privateDraft: true,
        children: [
          Text('Whole Artifact'),
          Text('Private note for the review.'),
        ],
      ),
    ],
  ),
);

@RaftPreviews('New comments divider', size: Size(340, 200))
Widget commentNewDividerPreview() => const SingleChildScrollView(
  primary: false,
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: RaftSpace.x3,
    children: [
      RaftCommentCard(
        children: [
          Text('Review Owner · 2 hours ago'),
          Text('Check the heading.'),
          RaftCommentNewDivider(label: '2 new replies'),
          Text('Agent · 5 minutes ago'),
          Text('Heading updated.'),
        ],
      ),
      RaftCommentCard(
        children: [
          RaftCommentNewDivider(label: '1 new comment'),
          Text('Peer Reviewer · just now'),
          Text('The footer needs more room.'),
        ],
      ),
    ],
  ),
);
