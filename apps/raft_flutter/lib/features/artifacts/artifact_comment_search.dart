// The comment list's search (Web v1.45 #proj-workspace:#341,
// packages/web/src/apps/artifacts/artifactCommentSearch.ts): the words
// searched for, which comments match them (the words the list shows, and
// their author's name), and where the words are in a text.
//
// This app draws a comment's text as written (no Markdown), so a comment is
// searched as it shows here: its text and its mentions as `@Name`.
import 'artifact_comment_models.dart';
import 'artifact_models.dart';

final _spaces = RegExp(r'\s+');
final _leadingMarks = RegExp(r'^[@#]+');

/// The words of [query]: split at spaces, each without a leading `@` or `#`,
/// in lower case, each once. Empty: not searching.
List<String> commentSearchTerms(String query) {
  final terms = <String>[];
  for (final word in query.trim().split(_spaces)) {
    final term = word.replaceFirst(_leadingMarks, '').toLowerCase();
    if (term.isNotEmpty && !terms.contains(term)) terms.add(term);
  }
  return terms;
}

/// A comment's words as the list shows them, mentions as [mention] names
/// them.
String commentSearchText(
  ArtifactComment comment,
  String Function(ArtifactActor actor) mention,
) => [
  for (final part in comment.body)
    if (part.actor case final actor?) mention(actor) else part.text,
].join();

/// What a search found: the threads to show and, in them, the comments that
/// match.
typedef ArtifactCommentSearchResult = ({
  Set<String> threads,
  Set<String> comments,
});

/// Every thread with a comment, its root or a reply, whose author's name or
/// words hold every term. A deleted comment shows neither, so never.
ArtifactCommentSearchResult searchCommentThreads(
  Iterable<ArtifactCommentThread> threads,
  List<String> terms, {
  required String Function(ArtifactActor actor) name,
  required String Function(ArtifactActor actor) mention,
}) {
  final found = <String>{}, matching = <String>{};
  for (final thread in threads) {
    for (final comment in [?thread.root, ...thread.replies]) {
      if (comment.deleted || terms.isEmpty) continue;
      final searched =
          '${name(comment.author)}\n${commentSearchText(comment, mention)}'
              .toLowerCase();
      if (!terms.every(searched.contains)) continue;
      matching.add(comment.id);
      found.add(thread.id);
    }
  }
  return (threads: found, comments: matching);
}

/// [text] cut into runs, each marked (a word searched for) or not; overlapping
/// and touching marks joined, and an `@` or `#` just before a mark taken into
/// it. Found in lower case, given back in [text]'s own characters.
List<(String, bool)> commentSearchParts(String text, List<String> terms) {
  if (text.isEmpty || terms.isEmpty) return [(text, false)];
  // The lower-case text, and for each of its units where in [text] the
  // character it came from starts.
  final folded = StringBuffer();
  final from = <int>[];
  var at = 0;
  for (final rune in text.runes) {
    final character = String.fromCharCode(rune);
    final lower = character.toLowerCase();
    for (var unit = 0; unit < lower.length; unit++) {
      from.add(at);
    }
    folded.write(lower);
    at += character.length;
  }
  from.add(text.length);
  final lower = folded.toString();
  int endOf(int foldedEnd) {
    final last = from[foldedEnd - 1];
    var next = foldedEnd;
    while (from[next] <= last && next < from.length - 1) {
      next++;
    }
    return from[next] > last + 1 ? from[next] : last + 1;
  }

  final ranges = <(int, int)>[];
  for (final term in terms) {
    for (
      var hit = lower.indexOf(term);
      hit >= 0;
      hit = lower.indexOf(term, hit + 1)
    ) {
      final start = from[hit];
      final mark =
          start > 0 && (text[start - 1] == '@' || text[start - 1] == '#');
      ranges.add((mark ? start - 1 : start, endOf(hit + term.length)));
    }
  }
  ranges.sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
  final joined = <(int, int)>[];
  for (final range in ranges) {
    if (joined.isNotEmpty && range.$1 <= joined.last.$2) {
      final last = joined.removeLast();
      joined.add((last.$1, range.$2 > last.$2 ? range.$2 : last.$2));
    } else {
      joined.add(range);
    }
  }
  final parts = <(String, bool)>[];
  var cursor = 0;
  for (final (start, end) in joined) {
    if (start > cursor) parts.add((text.substring(cursor, start), false));
    parts.add((text.substring(start, end), true));
    cursor = end;
  }
  if (cursor < text.length || parts.isEmpty) {
    parts.add((text.substring(cursor), false));
  }
  return parts;
}
