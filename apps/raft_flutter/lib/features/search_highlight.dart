import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

class SearchHighlight extends StatelessWidget {
  const SearchHighlight({
    super.key,
    required this.text,
    required this.query,
    required this.style,
    this.maxLines = 2,
    this.lead,
  });

  final String text, query;

  /// Plain text before [text], never highlighted (a "Not joined · " mark).
  final TextSpan? lead;
  final TextStyle style;
  final int maxLines;

  static RegExp? pattern(String query) {
    final terms = query.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return terms.isEmpty
        ? null
        : RegExp(terms.map(RegExp.escape).join('|'), caseSensitive: false);
  }

  @override
  Widget build(BuildContext context) {
    final recipe = RaftSearchRecipe(RaftTokens.of(context), mobile: false);
    final spans = <InlineSpan>[?lead];
    var start = 0;
    for (final match
        in pattern(query)?.allMatches(text) ?? const <RegExpMatch>[]) {
      if (match.start > start) {
        spans.add(TextSpan(text: text.substring(start, match.start)));
      }
      spans.addAll(recipe.match(match.group(0)!));
      start = match.end;
    }
    spans.add(TextSpan(text: text.substring(start)));
    return RaftCssLineBox(
      style: style,
      textScaler: MediaQuery.textScalerOf(context),
      physicalBaseline: true,
      child: RaftUnderlines(
        child: RaftSelectableParagraph(
          text: Text.rich(
            TextSpan(children: spans),
            semanticsLabel: '${lead?.toPlainText() ?? ''}$text',
            style: style,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
