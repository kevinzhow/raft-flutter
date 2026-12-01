import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:url_launcher/url_launcher.dart';

typedef RuntimeFormLinkOpener = FutureOr<void> Function(Uri uri);

Future<void> openRuntimeFormLink(Uri uri) async {
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

String runtimeFormHintPlain(String hint) =>
    parseRuntimeFormHint(hint).map((part) => part.text).join();

bool runtimeFormHintHasLinks(String hint) =>
    parseRuntimeFormHint(hint).any((part) => part.href != null);

class RuntimeFormHintText extends StatelessWidget {
  const RuntimeFormHintText({
    super.key,
    required this.hint,
    required this.style,
    this.open = openRuntimeFormLink,
  });
  final String hint;
  final TextStyle style;
  final RuntimeFormLinkOpener open;

  @override
  Widget build(BuildContext context) {
    final markSize = (style.fontSize ?? RaftTypeScale.caption.fontSize) * .857;
    final spans = <InlineSpan>[];
    for (final part in parseRuntimeFormHint(hint)) {
      final href = part.href;
      if (href == null) {
        spans.add(TextSpan(text: raftText(context, part.text)));
        continue;
      }
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: RaftSpace.half,
            children: [
              Semantics(
                link: true,
                linkUrl: Uri.parse(href),
                label:
                    '${part.text} ${raftText(context, '(opens in a new tab)')}',
                excludeSemantics: true,
                child: RaftTextLink(
                  label: part.text,
                  variant: RaftTextLinkVariant.strong,
                  scale: RaftTypeScale.caption,
                  onPressed: () =>
                      unawaited(Future.sync(() => open(Uri.parse(href)))),
                ),
              ),
              ExcludeSemantics(
                child: RaftIcon(
                  RaftGlyph.arrowUpRight,
                  size: markSize,
                  color: style.color,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Text.rich(TextSpan(style: style, children: spans));
  }
}
