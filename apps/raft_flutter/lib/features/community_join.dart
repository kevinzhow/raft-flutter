import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/server_error_code.dart';
import 'private_route_guard.dart';

const communityServerSlug = 'community';

const chineseCommunityServerSlug = 'community-cn';

bool isChineseCommunitySlug(String? slug) => slug == chineseCommunityServerSlug;

bool isAutoJoinCommunitySlug(String? slug) => slug == communityServerSlug;

/// What `POST /servers/join-community` answered.
sealed class CommunityJoinOutcome {
  const CommunityJoinOutcome();
}

class CommunityJoined extends CommunityJoinOutcome {
  const CommunityJoined();
}

class CommunityAgreementRequired extends CommunityJoinOutcome {
  const CommunityAgreementRequired(this.agreement);
  final Map<String, dynamic> agreement;
  String get id => '${agreement['id']}';
  String get title => '${agreement['title'] ?? ''}';
  String get bodyMarkdown => '${agreement['bodyMarkdown'] ?? ''}';
  int get version => (agreement['version'] as num?)?.toInt() ?? 1;
}

class CommunityJoinFailed extends CommunityJoinOutcome {
  const CommunityJoinFailed(this.error);

  final Object error;
}

Future<CommunityJoinOutcome> requestCommunityJoin(
  RaftClient client,
  String slug, {
  String? agreementId,
}) async {
  try {
    await client.post(
      '/servers/join-community',
      data: {'slug': slug, 'agreementId': ?agreementId},
    );
    return const CommunityJoined();
  } on RaftApiException catch (error) {
    final agreement = error.details['agreement'];
    if ((serverErrorIs(error, 'agreement_required') ||
            serverErrorIs(error, 'agreement_changed')) &&
        agreement is Map) {
      return CommunityAgreementRequired(Map<String, dynamic>.from(agreement));
    }
    return CommunityJoinFailed(error);
  }
}

String communityAgreementError(BuildContext context, Object error) =>
    serverErrorIs(error, 'agreement_changed')
    ? raftText(
        context,
        'The agreement was updated. Open the join action again to review the latest version.',
      )
    : raftText(context, 'Failed to join community server');

Future<bool> showCommunityAgreementDialog(
  BuildContext context, {
  required CommunityAgreementRequired agreement,
  required Future<void> Function(String agreementId) onAgree,
}) async {
  final joined = await showRaftDialog<bool>(
    context: context,
    barrierDismissible: false,
    routeSettings: const RouteSettings(name: PrivateRouteGuard.rootOwnedRoute),
    builder: (dialogContext) => RaftCommunityAgreementDialog(
      title: agreement.title,
      version: agreement.version,
      bodyMarkdown: agreement.bodyMarkdown,
      errorMessage: communityAgreementError,
      onClose: () => Navigator.of(dialogContext).pop(false),
      onAgree: () async {
        await onAgree(agreement.id);
        if (dialogContext.mounted) Navigator.of(dialogContext).pop(true);
      },
    ),
  );
  return joined == true;
}

Future<bool> joinCommunity(
  BuildContext Function() dialogContext,
  RaftClient client,
  String slug, {
  VoidCallback? beforeDialog,
}) async {
  final first = await requestCommunityJoin(client, slug);
  switch (first) {
    case CommunityJoined():
      return true;
    case CommunityJoinFailed(:final error):
      throw error;
    case CommunityAgreementRequired():
      beforeDialog?.call();
      final context = dialogContext();
      if (!context.mounted) return false;
      return showCommunityAgreementDialog(
        context,
        agreement: first,
        onAgree: (agreementId) async {
          final result = await requestCommunityJoin(
            client,
            slug,
            agreementId: agreementId,
          );
          switch (result) {
            case CommunityJoined():
              return;
            case CommunityAgreementRequired():
              throw const RaftApiException('agreement_changed');
            case CommunityJoinFailed(:final error):
              throw error;
          }
        },
      );
  }
}
