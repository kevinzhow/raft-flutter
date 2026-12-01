import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

class ArtifactOpenInBrowser extends StatelessWidget {
  const ArtifactOpenInBrowser({
    super.key,
    required this.title,
    required this.pageUrl,
    required this.open,
  });

  final String title;

  final Uri pageUrl;
  final Future<bool> Function(Uri) open;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: RaftTokens.of(context).panel,
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(RaftSpace.x6),
        child: RaftEmptyState(
          glyph: RaftGlyph.arrowUpRight,
          title: title,
          detail: '',
          action: RaftButton(
            key: const ValueKey('artifact-open-in-browser'),
            label: raftText(context, 'Open in browser'),
            glyph: RaftGlyph.arrowUpRight,
            tone: RaftButtonRecipeVariant.outline,
            size: RaftButtonRecipeSize.md,
            onPressed: () => open(pageUrl),
          ),
        ),
      ),
    ),
  );
}
