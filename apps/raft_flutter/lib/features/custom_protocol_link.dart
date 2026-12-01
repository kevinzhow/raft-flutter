import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart'
    show WebViewPlatform;

import 'artifact_link.dart';
import 'artifact_viewer.dart';
import 'private_app_invite.dart';

const customLinkProtocols = {'irc', 'ircs', 'xmpp', 'obsidian'};

bool isAllowedCustomProtocol(Uri uri) =>
    customLinkProtocols.contains(uri.scheme.toLowerCase());

Future<bool> confirmCustomProtocolLink(BuildContext context, Uri uri) {
  final tokens = RaftTokens.of(context);
  return showRaftAlertDialog(
    context: context,
    title: raftText(context, 'Open external link?'),
    content: Column(
      key: const ValueKey('custom-protocol-link-confirm'),
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: RaftSpace.x1,
      children: [
        RaftDialogDescription(
          raftFormat(
            context,
            'This link uses the {protocol} protocol and will open in an external application:',
            {'protocol': uri.scheme.toLowerCase()},
          ),
        ),
        Text(
          uri.toString(),
          style: RaftTypography.mono(tokens, size: 12.25, line: 18),
        ),
      ],
    ),
    confirmLabel: raftText(context, 'Open link'),
    cancelLabel: raftText(context, 'Cancel'),
    barrierDismissible: false,
  );
}

@visibleForTesting
bool? debugArtifactViewerSupported;

Future<void> openMessageLink(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  if (await PrivateAppInviteScope.open(context, uri)) return;
  if (!context.mounted) return;
  if (ArtifactLinks.matches(uri) &&
      (debugArtifactViewerSupported ?? WebViewPlatform.instance != null)) {
    await openArtifactLink(context, uri);
  } else if (['https', 'http', 'mailto'].contains(uri.scheme)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } else if (isAllowedCustomProtocol(uri) &&
      await confirmCustomProtocolLink(context, uri) &&
      context.mounted) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
