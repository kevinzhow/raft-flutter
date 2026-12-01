import 'dart:convert' show LineSplitter;

import 'package:markdown/markdown.dart' as md;

import 'markdown_autolink.dart';
import 'markdown_cjk_emphasis.dart';
import 'markdown_math.dart';
import 'message_ref_target.dart';

enum RaftMarkdownMode { document, compact, message }

const raftEscapeMark = '\uE7A1';

String raftStripEscapeMarks(String text) =>
    text.contains(raftEscapeMark) ? text.replaceAll(raftEscapeMark, '') : text;

class RaftClaimedText extends md.Text {
  RaftClaimedText(super.text);
}

const raftAngleLinkAttribute = 'raft-angle';

bool raftIsRetiredResourceRef(String target) =>
    RegExp(r'^\s*(?:computer|app):', caseSensitive: false).hasMatch(target);

const raftSingleTildeAttribute = 'raft-single-tilde';

const _splitTag = 'raft-split';

class _RaftEscapeSyntax extends md.InlineSyntax {
  _RaftEscapeSyntax() : super(r'\\([!-/:-@\[-`{-~])', startCharacter: 0x5c);

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(md.Text('$raftEscapeMark${match[1]!}'));
    return true;
  }
}

class _RaftStrikethroughSyntax extends md.DelimiterSyntax {
  _RaftStrikethroughSyntax()
    : super(
        '~+',
        requiresDelimiterRun: true,
        allowIntraWord: true,
        startCharacter: 0x7e,
        tags: [md.DelimiterTag('del-single', 1), md.DelimiterTag('del', 2)],
      );

  @override
  Iterable<md.Node>? close(
    md.InlineParser parser,
    md.Delimiter opener,
    md.Delimiter closer, {
    required String tag,
    required List<md.Node> Function() getChildren,
  }) {
    final element = md.Element('del', getChildren());
    if (tag == 'del-single') element.attributes[raftSingleTildeAttribute] = '1';
    return [element];
  }
}

final _labelledAngle = RegExp(r'\]\(<[^<>\n]+>\)?$');

class _RaftLinkSyntax extends md.LinkSyntax {
  @override
  Iterable<md.Node>? close(
    md.InlineParser parser,
    covariant md.SimpleDelimiter opener,
    md.Delimiter? closer, {
    String? tag,
    required List<md.Node> Function() getChildren,
  }) {
    final nodes = super.close(
      parser,
      opener,
      closer,
      tag: tag,
      getChildren: getChildren,
    );
    if (nodes == null) return null;
    final end = (parser.pos + 1).clamp(0, parser.source.length);
    final raw = parser.source.substring(opener.endPos, end);
    if (_labelledAngle.hasMatch(raw)) {
      for (final node in nodes) {
        if (node is md.Element && node.tag == 'a') {
          node.attributes[raftAngleLinkAttribute] = '1';
        }
      }
    }
    return nodes;
  }
}

class _RaftAutolinkSyntax extends md.AutolinkSyntax {
  @override
  bool onMatch(md.InlineParser parser, Match match) {
    final url = match[1]!;
    if (raftParseRefTarget(url) == null && !raftIsRetiredResourceRef(url)) {
      return super.onMatch(parser, match);
    }
    parser.addNode(
      md.Element.text('a', url)
        ..attributes['href'] = url
        ..attributes[raftAngleLinkAttribute] = '1',
    );
    return true;
  }
}

final _fenceLine = RegExp(r'^ {0,3}(?:`{3,}[^`]*|~{3,}.*)$');

class _RaftBlockquoteSyntax extends md.BlockSyntax {
  const _RaftBlockquoteSyntax();

  @override
  RegExp get pattern => const md.BlockquoteSyntax().pattern;

  @override
  md.Node parse(md.BlockParser parser) {
    final childLines = <md.Line>[];
    int? lazyStart;
    var lazyTail = false;
    while (!parser.isDone) {
      final line = parser.current;
      final match = pattern.firstMatch(line.content);
      if (match != null) {
        final markerStart = line.content.indexOf('>');
        var markerEnd = markerStart + 1;
        if (markerStart < line.content.length - 1) {
          final next = line.content.codeUnitAt(markerStart + 1);
          if (next == 0x20 || next == 0x09) markerEnd += 1;
        }
        childLines.add(md.Line(line.content.substring(markerEnd)));
        parser.advance();
        lazyTail = false;
        continue;
      }
      final last = childLines.last;
      final other = parser.blockSyntaxes.firstWhere((s) => s.canParse(parser));
      if (other is md.ParagraphSyntax &&
          !last.isBlankLine &&
          !_fenceLine.hasMatch(last.content)) {
        lazyStart ??= childLines.length;
        lazyTail = true;
        childLines.add(line);
        parser.advance();
      } else {
        break;
      }
    }
    if (lazyStart != null) {
      final before = md.BlockParser(
        childLines.sublist(0, lazyStart),
        parser.document,
      ).parseLines(parentSyntax: this);
      final last = before.isEmpty ? null : before.last;
      if (last is md.Element && last.tag == 'p') {
        final after = md.BlockParser(
          childLines.sublist(lazyStart),
          parser.document,
        ).parseLines();
        return md.Element(_splitTag, [
          md.Element('blockquote', before),
          ...after,
        ]);
      }
    }
    final children = md.BlockParser(
      childLines,
      parser.document,
    ).parseLines(disabledSetextHeading: lazyTail, parentSyntax: this);
    return md.Element('blockquote', children);
  }
}

md.ExtensionSet _extensions(RaftMarkdownMode mode) {
  final gfm = md.ExtensionSet.gitHubFlavored;
  final inline = <md.InlineSyntax>[
    if (mode == RaftMarkdownMode.message) ...[
      _RaftEscapeSyntax(),
      _RaftLinkSyntax(),
      _RaftAutolinkSyntax(),
      _RaftStrikethroughSyntax(),
    ],
    RaftMathTextSyntax(),
    ...raftCjkEmphasisSyntaxes(),
    RaftBareUrlSyntax(),
    ...gfm.inlineSyntaxes,
  ];
  if (mode == RaftMarkdownMode.document) {
    return md.ExtensionSet([
      const _SourceHeadingSyntax(),
      const RaftMathFlowSyntax(),
      ...gfm.blockSyntaxes,
    ], inline);
  }
  return md.ExtensionSet([
    const RaftMathFlowSyntax(),
    ...gfm.blockSyntaxes,
    const md.EmptyBlockSyntax(),
    const md.HtmlBlockSyntax(),
    const md.SetextHeaderSyntax(),
    const md.HeaderSyntax(),
    if (mode == RaftMarkdownMode.message)
      const _RaftBlockquoteSyntax()
    else
      const md.BlockquoteSyntax(),
    const md.HorizontalRuleSyntax(),
    const md.UnorderedListSyntax(),
    const md.OrderedListSyntax(),
    const md.LinkReferenceDefinitionSyntax(),
    const md.ParagraphSyntax(),
  ], inline);
}

List<md.Node> raftParseMarkdown(String source, RaftMarkdownMode mode) {
  final nodes = md.Document(
    extensionSet: _extensions(mode),
    withDefaultBlockSyntaxes: mode == RaftMarkdownMode.document,
    encodeHtml: false,
  ).parseLines(const LineSplitter().convert(source));
  raftFlattenNestedLinks(nodes);
  if (mode == RaftMarkdownMode.document) return nodes;
  if (mode == RaftMarkdownMode.compact) return _dedentProse(nodes);
  return _htmlAsParagraphs(_unwrapSplits(_dedentProse(nodes)), true);
}

md.Element raftCopyElement(md.Element element, List<md.Node> children) =>
    (element is RaftMarkdownHeadingElement
          ? RaftMarkdownHeadingElement(
              element.tag,
              children,
              element.sourceLine,
            )
          : md.Element(element.tag, children))
      ..attributes.addAll(element.attributes);

List<md.Node> _unwrapSplits(List<md.Node> nodes) {
  final out = <md.Node>[];
  for (final node in nodes) {
    if (node is md.Element && node.children != null) {
      final children = _unwrapSplits(node.children!);
      if (node.tag == _splitTag) {
        out.addAll(children);
      } else {
        out.add(raftCopyElement(node, children));
      }
    } else {
      out.add(node);
    }
  }
  return out;
}

List<md.Node> _htmlAsParagraphs(List<md.Node> nodes, bool blockLevel) {
  final out = <md.Node>[];
  for (final node in nodes) {
    if (node is md.Text && blockLevel) {
      out.add(md.Element('p', [md.Text(node.text.trimRight())]));
    } else if (node is md.Element && node.children != null) {
      out.add(
        raftCopyElement(
          node,
          _htmlAsParagraphs(node.children!, node.tag == 'blockquote'),
        ),
      );
    } else {
      out.add(node);
    }
  }
  return out;
}

final _lineIndent = RegExp(r'\n[ \t]+');

List<md.Node> _dedentProse(List<md.Node> nodes, [bool prose = false]) => [
  for (final (i, node) in nodes.indexed)
    if (node is md.Text && prose)
      md.Text(
        i == 0
            ? node.text.replaceAll(_lineIndent, '\n').trimLeft()
            : node.text.replaceAll(_lineIndent, '\n'),
      )
    else if (node is md.Element && node.children != null)
      raftCopyElement(
        node,
        _dedentProse(node.children!, node.tag == 'p' || node.tag == 'li'),
      )
    else
      node,
];

class RaftMarkdownHeadingElement extends md.Element {
  RaftMarkdownHeadingElement(super.tag, super.children, this.sourceLine);
  final int sourceLine;
}

class _SourceHeadingSyntax extends md.HeaderSyntax {
  const _SourceHeadingSyntax();
  @override
  md.Node parse(md.BlockParser parser) {
    final line = parser.lines.indexOf(parser.current) + 1;
    final element = super.parse(parser) as md.Element;
    return RaftMarkdownHeadingElement(element.tag, element.children ?? [], line)
      ..attributes.addAll(element.attributes);
  }
}
