/// Web's English and Chinese conjunctions for display lists.
String joinConjunction(List<String> parts, {required bool chinese}) {
  if (parts.length < 2) return parts.join();
  final head = parts.take(parts.length - 1);
  if (chinese) return '${head.join('、')}和${parts.last}';
  if (parts.length == 2) return '${parts.first} and ${parts.last}';
  return '${head.join(', ')}, and ${parts.last}';
}
