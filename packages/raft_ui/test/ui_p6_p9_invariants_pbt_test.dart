import 'dart:math' as math;
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

/// Deterministic PRNG helper for property-based tests.
class _Gen {
  _Gen(this.seed) : _rng = math.Random(seed);
  final int seed;
  final math.Random _rng;

  int intIn(int min, int max) => min + _rng.nextInt(max - min + 1);
  double doubleIn(double min, double max) =>
      min + _rng.nextDouble() * (max - min);
  bool bit() => _rng.nextBool();
  T pick<T>(List<T> xs) => xs[_rng.nextInt(xs.length)];
}

class _NonlinearPlatformScaler extends TextScaler {
  const _NonlinearPlatformScaler(this.boost);
  final double boost;

  @override
  double scale(double fontSize) =>
      fontSize + boost * (fontSize / (fontSize + 20.0));

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => scale(17) / 17;

  @override
  bool operator ==(Object other) =>
      other is _NonlinearPlatformScaler && other.boost == boost;

  @override
  int get hashCode => boost.hashCode;
}

Widget _app({
  required Widget child,
  bool dark = false,
  TargetPlatform platform = TargetPlatform.macOS,
  Size size = const Size(800, 600),
  double textScale = 1.0,
  EdgeInsets padding = EdgeInsets.zero,
  EdgeInsets viewInsets = EdgeInsets.zero,
  EdgeInsets viewPadding = EdgeInsets.zero,
  TextDirection direction = TextDirection.ltr,
  bool resizeToAvoidBottomInset = true,
}) => MaterialApp(
  theme: raftTheme(dark: dark, platform: platform),
  builder: (_, inner) => Directionality(
    textDirection: direction,
    child: MediaQuery(
      data: MediaQueryData(
        size: size,
        devicePixelRatio: 1,
        textScaler: TextScaler.linear(textScale),
        padding: padding,
        viewInsets: viewInsets,
        viewPadding: viewPadding,
      ),
      child: RaftTextScaling(child: inner!),
    ),
  ),
  home: Scaffold(
    resizeToAvoidBottomInset: resizeToAvoidBottomInset,
    body: child,
  ),
);

void main() {
  group('P6 Property-Based Tests (composer, selection & Markdown)', () {
    test('P6: raftSplitMarkdownBlocks preserves all sections, keeps code fences unbroken, and propagates link reference definitions across 200 seeds', () {
      for (var seed = 1; seed <= 200; seed++) {
        final g = _Gen(seed);
        final sections = g.intIn(2, 12);
        final target = g.intIn(80, 1200);
        final parts = <String>[];
        final tokens = <String>[];
        final fenceCount = <int>[0];

        for (var i = 0; i < sections; i++) {
          final tok = 'SEC_${seed}_$i';
          tokens.add(tok);
          final kind = g.intIn(0, 3);
          if (kind == 0) {
            final text = g.bit()
                ? 'Paragraph $tok with 中文内容 and emoji 🚀. ' * g.intIn(2, 6)
                : 'Plain prose $tok discussing [ref][r$seed]. ' * g.intIn(2, 6);
            parts.add('## Heading $tok\n\n$text');
          } else if (kind == 1) {
            // Fenced code block containing fake ATX headings inside it.
            final fence = g.bit() ? '```' : '~~~';
            final innerLines = List.generate(
              g.intIn(3, 18),
              (line) => '# fake heading inside fence $tok line $line',
            ).join('\n');
            fenceCount[0]++;
            parts.add('${fence}dart\n// $tok\n$innerLines\n$fence');
          } else if (kind == 2) {
            final items = List.generate(
              g.intIn(2, 8),
              (k) => '- item $tok-$k',
            ).join('\n');
            parts.add(items);
          } else {
            final rows = List.generate(
              g.intIn(2, 6),
              (k) => '| $tok | $k |',
            ).join('\n');
            parts.add('| col | val |\n|---|---|\n$rows');
          }
        }
        final hasDef = g.bit();
        final defLine = '[r$seed]: https://example.com/$seed';
        if (hasDef) parts.add(defLine);
        final markdown = parts.join('\n\n');

        final blocks = raftSplitMarkdownBlocks(markdown, target: target);
        expect(blocks, isNotEmpty, reason: 'seed=$seed');
        final joined = blocks.join('\n\n');
        for (final tok in tokens) {
          expect(joined, contains(tok), reason: 'seed=$seed lost $tok');
        }

        // No block may contain an unclosed fence.
        for (final block in blocks) {
          var open = '';
          for (final line in block.split('\n')) {
            final m = RegExp(r'^ {0,3}(`{3,}|~{3,})').firstMatch(line);
            final marker = m?.group(1);
            if (open.isNotEmpty) {
              if (marker != null &&
                  marker[0] == open[0] &&
                  marker.length >= open.length &&
                  line.trim() == marker) {
                open = '';
              }
            } else if (marker != null) {
              open = marker;
            }
          }
          expect(
            open,
            isEmpty,
            reason: 'seed=$seed fence split across blocks:\n$block',
          );
          if (hasDef && blocks.length > 1) {
            expect(
              block,
              contains(defLine),
              reason: 'seed=$seed missing link ref definition in block',
            );
          }
        }
      }
    });

    test('P6: raftExtractMarkdownOutline enforces h1..h3 depth, unique slugs, monotonic sourceLine, and fence exclusion across 200 seeds', () {
      const titles = [
        'Overview',
        'Café API',
        '中文标题',
        'ガイド',
        '한글 제목',
        'Same Title',
        '**Bold** `code`',
        '[Link text](https://example.com)',
        '!!!',
      ];
      for (var seed = 1; seed <= 200; seed++) {
        final g = _Gen(seed);
        final lines = <String>[];
        final hiddenHeadings = <String>{};
        var expectedCount = 0;

        final chunks = g.intIn(3, 14);
        for (var i = 0; i < chunks; i++) {
          final op = g.intIn(0, 4);
          if (op == 0) {
            final level = g.intIn(1, 6);
            final title = g.pick(titles);
            lines.add('${'#' * level} $title');
            if (level <= 3) expectedCount++;
          } else if (op == 1) {
            final title = 'Setext ${g.intIn(1, 5)}';
            lines.add(title);
            lines.add(g.bit() ? '=====' : '-----');
            expectedCount++;
          } else if (op == 2) {
            final fence = g.bit() ? '```' : '~~~';
            final secret = 'FencedSecret_${seed}_$i';
            hiddenHeadings.add(secret);
            lines.addAll([fence, '# $secret', '## $secret', fence]);
          } else if (op == 3) {
            lines.add('Regular paragraph line $i with 中文 and text.');
          } else {
            lines.add('');
          }
        }

        final md = lines.join('\n');
        final outline = raftExtractMarkdownOutline(md);
        expect(outline.length, expectedCount, reason: 'seed=$seed');

        final seenIds = <String>{};
        var prevLine = 0;
        for (final item in outline) {
          expect(item.level, inInclusiveRange(1, 3), reason: 'seed=$seed');
          expect(item.id, isNotEmpty, reason: 'seed=$seed');
          expect(seenIds.add(item.id), isTrue, reason: 'seed=$seed dup id');
          expect(
            item.sourceLine,
            greaterThan(prevLine),
            reason: 'seed=$seed non-monotonic sourceLine',
          );
          expect(item.sourceLine, lessThanOrEqualTo(lines.length));
          prevLine = item.sourceLine;
          for (final secret in hiddenHeadings) {
            expect(item.title, isNot(contains(secret)));
          }
          // raftHeadingOccurrence matches manual count of prior identical titles.
          final idx = outline.indexOf(item);
          final manual = outline
              .take(idx)
              .where((o) => o.title == item.title)
              .length;
          expect(raftHeadingOccurrence(outline, item), manual);
        }
      }
    });

    test('P6: RaftMarkdownFormat editing operations preserve valid selections, wrap involution, heading 3-cycle, and trigger whitespace rules across 250 seeds', () {
      const words = ['alpha', 'beta', '中文', 'delta', 'line', 'code123'];
      const marks = ['**', '*', '~~', '`'];

      for (var seed = 1; seed <= 250; seed++) {
        final g = _Gen(seed);
        final lineCount = g.intIn(1, 4);
        final text = [
          for (var l = 0; l < lineCount; l++)
            [for (var w = 0; w < g.intIn(1, 4); w++) g.pick(words)].join(' '),
        ].join('\n');
        final a = g.intIn(0, text.length);
        final b = g.intIn(0, text.length);
        final sel = TextSelection(
          baseOffset: math.min(a, b),
          extentOffset: math.max(a, b),
        );
        final v = TextEditingValue(text: text, selection: sel);

        void checkValid(TextEditingValue out, String op) {
          expect(
            out.selection.isValid,
            isTrue,
            reason: 'seed=$seed $op invalid selection',
          );
          expect(out.selection.start, inInclusiveRange(0, out.text.length));
          expect(out.selection.end, inInclusiveRange(0, out.text.length));
          expect(
            out.selection.start,
            lessThanOrEqualTo(out.selection.end),
            reason: 'seed=$seed $op inverted selection',
          );
        }

        // Wrap -> unwrap involution on non-empty selections.
        final mark = g.pick(marks);
        final wrapped = RaftMarkdownFormat.wrap(v, mark);
        checkValid(wrapped, 'wrap');
        if (!sel.isCollapsed) {
          final unwrapped = RaftMarkdownFormat.wrap(wrapped, mark);
          checkValid(unwrapped, 'unwrap');
          expect(unwrapped.text, v.text, reason: 'seed=$seed mark=$mark');
        }

        // Ordered line prefix toggles cleanly back to original when applied twice.
        final ord1 = RaftMarkdownFormat.linePrefix(v, '', ordered: true);
        checkValid(ord1, 'ordered1');
        final ord2 = RaftMarkdownFormat.linePrefix(ord1, '', ordered: true);
        checkValid(ord2, 'ordered2');
        expect(ord2.text, v.text, reason: 'seed=$seed ordered toggle');

        // Heading cycles: none -> ## -> ### -> none.
        final h1 = RaftMarkdownFormat.heading(v);
        checkValid(h1, 'h1');
        final h2 = RaftMarkdownFormat.heading(h1);
        checkValid(h2, 'h2');
        final h3 = RaftMarkdownFormat.heading(h2);
        checkValid(h3, 'h3');
        expect(h3.text, v.text, reason: 'seed=$seed heading 3-cycle');

        // Code block, link, insert, and trigger all maintain valid selection bounds.
        checkValid(RaftMarkdownFormat.codeBlock(v), 'codeBlock');
        checkValid(RaftMarkdownFormat.link(v), 'link');
        checkValid(RaftMarkdownFormat.insert(v, 'snippet'), 'insert');

        final trigMark = g.bit() ? '@' : '#';
        final trig = RaftMarkdownFormat.trigger(v, trigMark);
        checkValid(trig, 'trigger');
        final end = trig.selection.end;
        expect(trig.text[end - 1], trigMark);
        if (end >= 2) {
          expect(
            RegExp(r'\s').hasMatch(trig.text[end - 2]),
            isTrue,
            reason: 'seed=$seed trigger must follow whitespace or start',
          );
        }

        // Invalid selection (-1) falls back cleanly to end of draft.
        final invalid = TextEditingValue(text: text);
        checkValid(RaftMarkdownFormat.wrap(invalid, '**'), 'invalid-wrap');
        checkValid(RaftMarkdownFormat.heading(invalid), 'invalid-heading');
      }
    });

    test('P6: structured mentions, composer triggers, CJK mention handle resolution, and quote formatting invariants across 250 seeds', () {
      const names = ['alice', 'ops', 'sam_1', 'dev-2', 'bob'];
      const cjkSuffixes = ['的', 'さん', '와', '测试'];

      for (var seed = 1; seed <= 250; seed++) {
        final g = _Gen(seed);
        final name = g.pick(names);
        final suffix = g.pick(cjkSuffixes);

        // Prose mention (including immediately after CJK text) appears;
        // letter/CJK continuation, code spans, fences, and escapes do not.
        expect(
          raftStructuredMentionAppears('$suffix@$name world', name),
          isTrue,
          reason: 'seed=$seed CJK prefix + prose',
        );
        expect(
          raftStructuredMentionAppears('$suffix@$name$suffix', name),
          isFalse,
          reason: 'seed=$seed CJK continuation must not match',
        );
        expect(
          raftStructuredMentionAppears('check `@$name` please', name),
          isFalse,
          reason: 'seed=$seed inline code',
        );
        expect(
          raftStructuredMentionAppears('```\n@$name\n```', name),
          isFalse,
          reason: 'seed=$seed fenced code',
        );
        expect(
          raftStructuredMentionAppears(
            r'\<@'
            '$name>',
            name,
          ),
          isFalse,
          reason: 'seed=$seed escaped angle mention',
        );
        expect(
          raftStructuredMentionAppears('hello @${name}extra', name),
          isFalse,
          reason: 'seed=$seed prefix collision',
        );

        // Composer trigger detects active @/# outside code, suppressed inside code.
        final query = g.bit() ? '' : name.substring(0, g.intIn(1, name.length));
        final prefix = g.bit() ? '@' : '#';
        final proseText = 'Draft $prefix$query';
        final trig = raftComposerTrigger(proseText, proseText.length);
        expect(trig, isNotNull, reason: 'seed=$seed');
        expect(trig!.prefix, prefix);
        expect(trig.query, query);
        expect(trig.end, proseText.length);
        expect(trig.start, lessThan(trig.end));

        expect(
          raftComposerTrigger(
            '`$prefix$query',
            1 + prefix.length + query.length,
          ),
          isNull,
          reason: 'seed=$seed open inline code',
        );
        expect(
          raftComposerTrigger(
            '```\n$prefix$query',
            4 + prefix.length + query.length,
          ),
          isNull,
          reason: 'seed=$seed open fence',
        );
        expect(raftComposerTrigger(proseText, -1), isNull);
        expect(raftComposerTrigger(proseText, proseText.length + 1), isNull);

        // raftResolveMentionHandle: exact match, unambiguous Latin->CJK split, ambiguous rejection.
        final known = {name};
        final exact = raftResolveMentionHandle(name, known.contains);
        expect(exact, (handle: name, suffix: ''));
        final split = raftResolveMentionHandle('$name$suffix', known.contains);
        expect(split, (handle: name, suffix: suffix));
        final ambiguousKnown = {name, '${name}君'};
        expect(
          raftResolveMentionHandle('${name}君的', ambiguousKnown.contains),
          isNull,
          reason: 'seed=$seed longer known prefix must stay unresolved',
        );

        // Quote formatting normalizes CRLF/CR, prefixes every line, and appends cleanly.
        final rawLines = [
          for (var i = 0; i < g.intIn(1, 5); i++)
            g.bit() ? 'line $i $suffix' : '',
        ];
        final nl = g.pick(['\n', '\r\n', '\r']);
        final raw = '${rawLines.join(nl)}   ';
        final quoted = raftFormatSelectedTextQuote(raw);
        expect(quoted, isNot(contains('\r')));
        for (final l in quoted.split('\n')) {
          expect(l == '>' || l.startsWith('> '), isTrue, reason: 'seed=$seed');
        }
        final existing = g.bit() ? '' : 'Existing draft  \n';
        final appended = raftAppendQuoteToComposer(existing, quoted);
        expect(appended.endsWith('\n\n'), isTrue);
        if (existing.isEmpty) {
          expect(appended, '$quoted\n\n');
        } else {
          expect(appended, 'Existing draft\n\n$quoted\n\n');
        }
      }
    });

    testWidgets(
      'P6: RaftSelectionArea + RaftMessageBody survives singular transforms and code-fence sectioning across randomized pointer sweeps',
      (t) async {
        addTearDown(() => t.pumpWidget(const SizedBox()));
        const md =
            'Intro with @alice and 中文.\n\n'
            '```dart\nfinal x = 1;\nfinal y = 2;\n```\n\n'
            'Trailing paragraph after code fence.';
        await t.pumpWidget(
          _app(
            child: RaftSelectionArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const RaftMessageBody(
                    content: md,
                    joinsAmbientSelection: true,
                  ),
                  // Zero-scale wrapper produces a singular paint transform for _JoinedDelegate.
                  Transform.scale(
                    scale: 0,
                    child: const RaftMessageBody(
                      content: 'Hidden singular block',
                      joinsAmbientSelection: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await t.pump();

        // Sweep pointer drags across the selectable message body.
        final rect = t.getRect(find.byType(RaftMessageBody).first);
        final g = _Gen(601);
        for (var i = 0; i < 8; i++) {
          final start = Offset(
            g.doubleIn(rect.left + 2, rect.right - 2),
            g.doubleIn(rect.top + 2, rect.bottom - 2),
          );
          final end = Offset(
            g.doubleIn(rect.left + 2, rect.right - 2),
            g.doubleIn(rect.top + 2, rect.bottom - 2),
          );
          final gesture = await t.startGesture(
            start,
            kind: PointerDeviceKind.mouse,
          );
          await gesture.moveTo(end);
          await gesture.up();
          await t.pump();
          expect(t.takeException(), isNull, reason: 'sweep=$i');
        }
      },
    );
  });

  group('P7 Property-Based Tests (media, attachments, gallery & avatars)', () {
    test('P7: raftSizedImageTarget and raftPhysicalExtent preserve never-upscale, cover/fit bounds, and bucket invariants across 400 seeds', () {
      for (var seed = 1; seed <= 400; seed++) {
        final g = _Gen(seed);
        final dpr = g.doubleIn(0.75, 4.0);
        final logical = g.doubleIn(0.1, 2000.0);
        final phys = raftPhysicalExtent(logical, dpr);
        expect(phys, greaterThanOrEqualTo(1));
        expect(phys, greaterThanOrEqualTo((logical * dpr - 1e-6).floor()));

        final iw = g.intIn(1, 6000);
        final ih = g.intIn(1, 6000);
        final tw = g.intIn(0, 4) == 0 ? null : g.intIn(1, 3000);
        final th = (tw == null || g.intIn(0, 4) != 0) ? g.intIn(1, 3000) : null;
        final cover = g.bit();

        final target = raftSizedImageTarget(
          intrinsicWidth: iw,
          intrinsicHeight: ih,
          width: tw,
          height: th,
          cover: cover,
        );

        // Never upscales and always positive.
        expect(target.width, inInclusiveRange(1, iw), reason: 'seed=$seed');
        expect(target.height, inInclusiveRange(1, ih), reason: 'seed=$seed');

        if (!cover && tw != null && th != null && tw < iw && th < ih) {
          // Fit policy: decoded size fits within box (+1px ceil rounding).
          expect(target.width, lessThanOrEqualTo(tw + 1));
          expect(target.height, lessThanOrEqualTo(th + 1));
        }
        if (cover && tw != null && th != null && iw >= tw && ih >= th) {
          // Cover policy: both axes cover the target box.
          expect(target.width, greaterThanOrEqualTo(tw));
          expect(target.height, greaterThanOrEqualTo(th));
        }

        // raftSizedImage returns raw provider unchanged when both dimensions are unusable.
        final raw = raftPublicNetworkImage('https://example.com/$seed.png');
        expect(
          identical(
            raftSizedImage(
              raw,
              logicalWidth: null,
              logicalHeight: -5,
              devicePixelRatio: dpr,
            ),
            raw,
          ),
          isTrue,
        );
        final bucketed = raftSizedImage(
          raw,
          logicalWidth: logical,
          logicalHeight: logical,
          devicePixelRatio: dpr,
          bucket: true,
        );
        expect(bucketed, isA<RaftSizedImageProvider>());
        final sized = bucketed as RaftSizedImageProvider;
        expect(sized.width! % raftImageBucketStep, 0);
        expect(sized.height! % raftImageBucketStep, 0);
      }
    });

    test('P7: raftImageGalleryRows and AttachmentComponentRecipe.imageSize maintain exact index partition, wide-row isolation, and finite aspect bounds across 300 seeds', () {
      final recipe = AttachmentComponentRecipe(RaftTokens.theme());

      for (var seed = 1; seed <= 300; seed++) {
        final g = _Gen(seed);
        final n = g.intIn(1, 14);
        final images = <({double? width, double? height})>[];
        for (var i = 0; i < n; i++) {
          final kind = g.intIn(0, 4);
          if (kind == 0) {
            images.add((width: null, height: null));
          } else if (kind == 1) {
            // Wide panorama (>= 2.2 aspect)
            final h = g.doubleIn(100, 400);
            images.add((width: h * g.doubleIn(2.25, 4.0), height: h));
          } else if (kind == 2) {
            // Tall portrait
            final w = g.doubleIn(100, 400);
            images.add((width: w, height: w * g.doubleIn(2.0, 4.0)));
          } else if (kind == 3) {
            // Degenerate zero/negative dims
            images.add((width: 0, height: -10));
          } else {
            images.add((
              width: g.doubleIn(200, 800),
              height: g.doubleIn(200, 800),
            ));
          }
        }

        final rows = raftImageGalleryRows(images);
        final flat = [for (final r in rows) ...r];
        expect(
          flat,
          List.generate(n, (i) => i),
          reason: 'seed=$seed gallery partition mismatch',
        );
        for (final row in rows) {
          expect(row.length, inInclusiveRange(1, 3), reason: 'seed=$seed');
          for (final idx in row) {
            final img = images[idx];
            final isWide =
                img.width != null &&
                img.height != null &&
                img.width! > 0 &&
                img.height! > 0 &&
                img.width! / img.height! >= AttachmentPrimitive.wideAspect;
            if (isWide) {
              expect(row, [idx], reason: 'seed=$seed wide image not solo');
            }
          }
        }

        // Single-image sizing math across arbitrary viewports & image dimensions.
        final viewport = g.doubleIn(200, 2000);
        final avail = g.doubleIn(40, 1800);
        final sample = g.pick(images);
        final size = recipe.imageSize(
          viewportWidth: viewport,
          availableWidth: avail,
          width: sample.width,
          height: sample.height,
        );
        expect(size.width.isFinite && size.width > 0, isTrue);
        expect(size.height.isFinite && size.height > 0, isTrue);
        expect(
          size.width,
          lessThanOrEqualTo(avail + 1e-6),
          reason: 'seed=$seed exceeded availableWidth',
        );
        if (sample.width != null &&
            sample.height != null &&
            sample.width! > 0 &&
            sample.height! > 0) {
          expect(
            size.width / size.height,
            closeTo(sample.width! / sample.height!, 1e-3),
            reason: 'seed=$seed aspect ratio drifted',
          );
        }
      }
    });

    test('P7: RaftHumanAvatarRecipe parse/read round-trip, option rejection, and composeRaftHumanAvatar pixel invariants across 250 seeds', () {
      for (var seed = 1; seed <= 250; seed++) {
        final g = _Gen(seed);
        final recipe = RaftHumanAvatarRecipe.randomLook(math.Random(seed));
        final auto = g.bit();
        final wire = recipe.serialize(auto: auto);

        expect(isHumanAvatarUrl(wire), isTrue, reason: 'seed=$seed');
        expect(isAutoHumanAvatarUrl(wire), auto, reason: 'seed=$seed');
        expect(RaftHumanAvatarRecipe.parse(wire), recipe);
        expect(RaftHumanAvatarRecipe.read(wire), recipe);

        // Invalid option leaves recipe unchanged; valid option updates only that field.
        final field = g.pick(RaftHumanAvatarField.values);
        expect(recipe.withOption(field, 'bogus-$seed'), recipe);
        final nextOpt = g.pick(field.ids);
        final updated = recipe.withOption(field, nextOpt);
        expect(updated[field], nextOpt);
        for (final other in RaftHumanAvatarField.values) {
          if (other != field) expect(updated[other], recipe[other]);
        }

        // Unknown field value: strict parse rejects, lenient read falls back to default.
        final corrupted = wire.replaceFirst(
          recipe[RaftHumanAvatarField.background],
          'unknownbg',
        );
        expect(RaftHumanAvatarRecipe.parse(corrupted), isNull);
        final lenient = RaftHumanAvatarRecipe.read(corrupted);
        expect(lenient, isNotNull);
        expect(
          lenient![RaftHumanAvatarField.background],
          RaftHumanAvatarField.background.defaultId,
        );

        // Future version: strict parse rejects, lenient read returns defaults.
        expect(RaftHumanAvatarRecipe.parse('pixel-human:v2:a.b'), isNull);
        expect(
          RaftHumanAvatarRecipe.read('pixel-human:v2:a.b'),
          RaftHumanAvatarRecipe.defaults,
        );
        expect(isHumanAvatarUrl('https://example.com/a.png'), isFalse);
        expect(isHumanAvatarUrl('pixel-human:v1:${'a' * 130}'), isFalse);

        // Raster composition produces exact size*size opaque pixel grid.
        final art = composeRaftHumanAvatar(recipe);
        expect(art.size, greaterThan(0));
        expect(art.pixels.length, art.size * art.size);
        expect(art.background >>> 24, 0xFF);
      }
    });

    testWidgets(
      'P7: RaftAttachmentGallery and RaftFilePreview render without overflow across randomized viewports, scales, and image counts',
      (t) async {
        addTearDown(() => t.pumpWidget(const SizedBox()));
        final g = _Gen(704);
        final configs = [
          (const Size(320, 640), 1.0, 1),
          (const Size(375, 812), 1.6, 4),
          (const Size(640, 800), 1.35, 3),
          (const Size(1200, 800), 2.0, 5),
        ];
        for (final (viewport, scale, count) in configs) {
          final dims = [
            for (var i = 0; i < count; i++)
              (
                width: g.bit() ? g.doubleIn(150, 900) : null,
                height: g.bit() ? g.doubleIn(150, 600) : null,
              ),
          ];
          await t.pumpWidget(
            _app(
              size: viewport,
              textScale: scale,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RaftAttachmentGallery(
                      dimensions: dims,
                      itemBuilder: (idx, extent, fit) => SizedBox.fromSize(
                        size: extent,
                        child: DecoratedBox(
                          decoration: const BoxDecoration(color: Colors.grey),
                          child: Center(child: Text('$idx')),
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final kind in RaftFilePreviewKind.values)
                          RaftFilePreview(kind: kind, label: 'PDF'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
          await t.pump();
          expect(
            t.takeException(),
            isNull,
            reason: 'viewport=$viewport scale=$scale count=$count',
          );
        }
      },
    );
  });

  group(
    'P8 Property-Based Tests (text scaling, breakpoints & responsive layout)',
    () {
      test('P8: RaftTextScaler preserves monotonicity, identity at 1.0, Dynamic Type compression, and nonlinear pass-through across 400 seeds', () {
        for (var seed = 1; seed <= 400; seed++) {
          final g = _Gen(seed);
          final f1 = g.doubleIn(0.6, 3.8);
          final f2 = f1 + g.doubleIn(0.01, 1.0);
          final s1 = RaftTextScaler(TextScaler.linear(f1));
          final s2 = RaftTextScaler(TextScaler.linear(f2));
          expect(s1.appliesCurve, isTrue);

          final sz1 = g.doubleIn(8.0, 48.0);
          final sz2 = sz1 + g.doubleIn(0.5, 24.0);
          final out1 = s1.scale(sz1);
          final out2 = s1.scale(sz2);
          expect(out1.isFinite && out1 > 0, isTrue);
          expect(
            out2,
            greaterThanOrEqualTo(out1),
            reason: 'seed=$seed font-size monotonicity',
          );
          expect(
            s2.scale(sz1),
            greaterThanOrEqualTo(out1 - 1e-9),
            reason: 'seed=$seed factor monotonicity',
          );

          // Reduction (factor <= 1.0) is strictly linear; identity at 1.0.
          if (f1 <= 1.0) {
            expect(out1, closeTo(sz1 * f1, 1e-9));
          } else {
            // Dynamic Type compression: large titles grow less proportionally than body/caption.
            expect(
              s1.scale(34) / 34,
              lessThanOrEqualTo(s1.scale(17) / 17 + 1e-9),
              reason: 'seed=$seed f=$f1',
            );
            expect(
              s1.scale(17) / 17,
              lessThanOrEqualTo(s1.scale(12) / 12 + 1e-9),
              reason: 'seed=$seed f=$f1',
            );
          }

          // Accessibility threshold matches body >= 28pt (Accessibility 1).
          final isAcc = raftIsAccessibilityTextSize(s1);
          expect(isAcc, f1 >= (28 / 17) - 1e-6, reason: 'seed=$seed f=$f1');

          // Nonlinear platform scalers pass through untouched.
          final nonlinear = _NonlinearPlatformScaler(g.doubleIn(2.0, 14.0));
          final wrapped = RaftTextScaler(nonlinear);
          expect(wrapped.appliesCurve, isFalse);
          expect(wrapped.scale(sz1), nonlinear.scale(sz1));
        }
      });

      test('P8: RaftViewportBreakpointScope.bandWidth and RaftWindowClass satisfy idempotence, RTL XOR symmetry, and fold-strip avoidance across 300 seeds', () {
        for (var seed = 1; seed <= 300; seed++) {
          final g = _Gen(seed);
          final w = g.doubleIn(0.0, 2500.0);
          final band = RaftViewportBreakpointScope.bandWidth(w);
          // Idempotence and identical breakpoint classification.
          expect(
            RaftViewportBreakpointScope.bandWidth(band),
            band,
            reason: 'seed=$seed w=$w',
          );
          for (final bp in RaftViewportBreakpointScope.breakpoints) {
            expect(w < bp, band < bp, reason: 'seed=$seed w=$w bp=$bp');
          }

          // RTL XOR symmetry for rail side placement.
          final side = g.bit() ? RaftRailSide.start : RaftRailSide.end;
          final dir = g.bit() ? TextDirection.ltr : TextDirection.rtl;
          expect(
            RaftRailSideScope.onRight(side, dir),
            (side == RaftRailSide.end) != (dir == TextDirection.rtl),
          );

          // Window class + fold avoidance invariants.
          final width = g.doubleIn(240, 1400);
          final height = g.doubleIn(320, 1400);
          final size = Size(width, height);
          final basePlacement = RaftWindowClass.phoneNavigationFor(
            size,
            textDirection: dir,
            railSide: side,
          );
          if (width < RaftWindowClass.wideAspectMinWidth) {
            expect(basePlacement, RaftNavigationPlacement.bottom);
          }
          if (width >= RaftWindowClass.railMinWidth) {
            expect(basePlacement, RaftNavigationPlacement.rail);
          }

          // A separating vertical hinge directly inside the rail strip forces bottom bar.
          final onRight = RaftRailSideScope.onRight(side, dir);
          final hingeX = onRight ? width - 20.0 : 20.0;
          final hinge = DisplayFeature(
            bounds: Rect.fromLTWH(hingeX, 0, 8, height),
            type: DisplayFeatureType.hinge,
            state: DisplayFeatureState.postureHalfOpened,
          );
          expect(
            RaftWindowClass.phoneNavigationFor(
              size,
              displayFeatures: [hinge],
              textDirection: dir,
              railSide: side,
            ),
            RaftNavigationPlacement.bottom,
            reason: 'seed=$seed hinge inside rail strip must keep bottom bar',
          );
          expect(
            RaftWindowClass.desktopNavigationOnRight(
              size,
              followsSide: true,
              railSide: side,
              textDirection: dir,
              columnWidth: 280,
              displayFeatures: () => [
                DisplayFeature(
                  bounds: Rect.fromLTWH(width - 100, 0, 8, height),
                  type: DisplayFeatureType.hinge,
                  state: DisplayFeatureState.postureHalfOpened,
                ),
              ],
            ),
            isFalse,
            reason: 'seed=$seed fold cutting right desktop column keeps left',
          );
        }
      });

      testWidgets(
        'P8: RaftChrome scale cap (<=1.35x), RaftScaled growth, and RaftFitToolbar stay overflow-free across randomized widths and text scales',
        (t) async {
          addTearDown(() => t.pumpWidget(const SizedBox()));
          final matrix = [
            (320.0, 0.8),
            (390.0, 1.0),
            (480.0, 1.35),
            (768.0, 1.6),
            (1200.0, 2.0),
          ];

          for (final (width, scale) in matrix) {
            late TextScaler contentScaler;
            late TextScaler chromeScaler;
            late bool engaged;
            late double scaledExtent;
            await t.pumpWidget(
              _app(
                size: Size(width, 700),
                textScale: scale,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Builder(
                      builder: (outerCtx) {
                        contentScaler = MediaQuery.textScalerOf(outerCtx);
                        return RaftChrome(
                          child: Builder(
                            builder: (ctx) {
                              chromeScaler = MediaQuery.textScalerOf(ctx);
                              engaged = RaftChrome.engagedOf(ctx);
                              scaledExtent = RaftScaled.extent(
                                ctx,
                                24,
                                fontSize: 14,
                              );
                              return RaftScaled.lineBox(
                                ctx,
                                height: 28,
                                child: const Text('Chrome label'),
                              );
                            },
                          ),
                        );
                      },
                    ),
                    RaftFitToolbar(
                      wrap: true,
                      children: [
                        const RaftFitSearch(
                          semanticLabel: 'Search',
                          hintText: 'Search…',
                          collapseOrder: 70,
                        ),
                        RaftFitGroup(
                          wrapOrder: 30,
                          items: [
                            RaftFitPicker(
                              label: 'Status',
                              glyph: RaftGlyph.arrowDownWideNarrow,
                              labelOrder: 20,
                              onPressed: () {},
                            ),
                            RaftFitButton(
                              label: 'Sort',
                              glyph: RaftGlyph.arrowUpDown,
                              labelOrder: 10,
                              onPressed: () {},
                            ),
                          ],
                        ),
                        RaftFitGroup(
                          firstLine: true,
                          items: [
                            const RaftFitMore(),
                            RaftFitButton(
                              label: 'Add computer',
                              glyph: RaftGlyph.plus,
                              plusOrder: 40,
                              onPressed: () {},
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
            await t.pump();
            await t.pump();

            for (final probe in [11.0, 13.0, 17.0]) {
              expect(
                chromeScaler.scale(probe),
                lessThanOrEqualTo(
                  probe * RaftTextScaling.chromeMaxScale + 1e-6,
                ),
                reason: 'width=$width scale=$scale probe=$probe',
              );
            }
            final shouldEngage = [11.0, 13.0, 17.0].any(
              (p) =>
                  contentScaler.scale(p) >
                  p * RaftTextScaling.chromeMaxScale + 1e-6,
            );
            expect(
              engaged,
              shouldEngage,
              reason: 'width=$width scale=$scale engaged',
            );
            expect(scaledExtent.isFinite && scaledExtent >= 24.0, isTrue);
            expect(
              t.takeException(),
              isNull,
              reason: 'width=$width scale=$scale layout exception',
            );
          }
        },
      );
    },
  );

  group('P9 Property-Based Tests (tasks, artifacts, raftbench & fleet)', () {
    test('P9: task transition vocabulary, RaftbenchWindow alignment, RaftbenchTaskSnapshot validation, and evidence target parsing across 250 seeds', () {
      // Exhaustive task status & transition integrity.
      expect(raftTaskStatuses.toSet(), hasLength(raftTaskStatuses.length));
      for (final s in raftTaskStatusVocabulary) {
        expect(raftTaskStatusLabel(s), isNotEmpty);
      }
      for (final s in raftTaskCreateStatuses) {
        expect(raftTaskStatusVocabulary, contains(s));
      }
      for (final entry in raftTaskTransitions.entries) {
        expect(raftTaskStatuses, contains(entry.key));
        for (final next in entry.value) {
          expect(raftTaskStatuses, contains(next));
          expect(next, isNot(entry.key));
        }
      }

      const dayMs = 86400000;
      for (var seed = 1; seed <= 250; seed++) {
        final g = _Gen(seed);
        final days = g.intIn(1, 90);
        final now = DateTime.utc(
          g.intIn(2024, 2028),
          g.intIn(1, 12),
          g.intIn(1, 28),
          g.intIn(0, 23),
          g.intIn(0, 59),
        );
        final win = RaftbenchWindow.at(now, days: days);
        expect(win.days, days);
        expect(win.end % dayMs, 0, reason: 'seed=$seed UTC midnight');
        expect(win.end - win.start, days * dayMs);
        expect(win.start - win.previousStart, days * dayMs);
        expect(
          () => RaftbenchWindow.at(now, days: g.bit() ? 0 : 91),
          throwsFormatException,
        );

        // Valid snapshot satisfies status & creator conservation sums;
        // negative count, NaN hours, bad date, or broken sums throw FormatException.
        final backlog = g.intIn(0, 30);
        final todo = g.intIn(0, 30);
        final inProgress = g.intIn(0, 30);
        final inReview = g.intIn(0, 30);
        final done = g.intIn(0, 30);
        final closed = g.intIn(0, 30);
        final total = backlog + todo + inProgress + inReview + done + closed;
        final humanCreated = g.intIn(0, total);
        final agentCreated = total - humanCreated;
        final validPayload = <String, Object?>{
          'surfaces': g.intIn(0, 10),
          'total': total,
          'backlog': backlog,
          'todo': todo,
          'inProgress': inProgress,
          'inReview': inReview,
          'done': done,
          'closed': closed,
          'humanCreated': humanCreated,
          'agentCreated': agentCreated,
          'durationSamples': g.intIn(0, 100),
          'medianHours': g.bit() ? null : g.doubleIn(0, 240),
          'p90Hours': g.bit() ? null : g.doubleIn(0, 480),
          'firstCreatedAt': g.bit() ? null : now.toIso8601String(),
          'latestCreatedAt': now.toIso8601String(),
          'latestUpdatedAt': now.toIso8601String(),
        };
        final parsed = RaftbenchTaskSnapshot.parse(validPayload);
        expect(parsed.total, total);

        final badPayload = Map<String, Object?>.from(validPayload);
        switch (seed % 5) {
          case 0:
            badPayload['todo'] = -1;
          case 1:
            badPayload['medianHours'] = double.nan;
          case 2:
            badPayload['latestUpdatedAt'] = 'not-a-date';
          case 3:
            badPayload['total'] = total + 1;
          default:
            badPayload['agentCreated'] = agentCreated + 1;
        }
        expect(
          () => RaftbenchTaskSnapshot.parse(badPayload),
          throwsFormatException,
          reason: 'seed=$seed bad snapshot',
        );

        // Evidence target parsing & option lookup (with/without # and thread shortId).
        final chan = g.pick(['general', 'raft-flutter', '研发频道', 'ops_1']);
        final shortId = g.bit() ? null : 'a1b2c3d4';
        final target =
            '${g.bit() ? '#' : ''}$chan${shortId == null ? '' : ':$shortId'}';
        final split = raftbenchParseEvidenceTarget(target);
        expect(split.channelName, chan);
        expect(split.threadShortId, shortId);

        final options = [
          RaftbenchOption('c-$seed', g.bit() ? '#$chan' : chan),
          const RaftbenchOption('other', '#unrelated'),
        ];
        final matched = raftbenchEvidenceSource(
          options,
          RaftbenchEvidenceRef(target, 'm1'),
        );
        expect(matched?.value, 'c-$seed');
      }
    });

    testWidgets(
      'P9: RaftTaskCard, RaftTaskFilterControl, RaftArtifactCollectionLayout, RaftRackUsageCell, and RaftRuntimeDetectionNotice handle CJK, long strings, edge statuses, and text scaling without overflow',
      (t) async {
        addTearDown(() => t.pumpWidget(const SizedBox()));
        final scenarios = [
          (false, 0.8, 'todo', RaftRackUsageKind.value, 145),
          (true, 1.0, 'backlog', RaftRackUsageKind.pending, 0),
          (false, 1.6, 'in_progress', RaftRackUsageKind.step, 85),
          (true, 2.0, 'unknown_status', RaftRackUsageKind.dash, 100),
        ];

        for (final (dark, scale, status, usageKind, usedPct) in scenarios) {
          await t.pumpWidget(
            _app(
              dark: dark,
              size: const Size(420, 900),
              textScale: scale,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RaftTaskFilterControl(
                      value: 'all',
                      counts: const {'all': 123, 'todo': 0, 'in_progress': 9},
                      onChanged: (_) {},
                    ),
                    const SizedBox(height: 8),
                    RaftTaskCard(
                      title: '超长任务标题 VeryLongIdentifierWithoutSpaces_1234567890 任务验证',
                      number: '#388',
                      status: status,
                      channel: '#raft-flutter',
                      description: '多行描述 with CJK 中文 and English copy for reflow checks.',
                      assignee: 'Sam',
                      selected: dark,
                      statusOptions: raftTaskStatuses,
                      onStatus: (_) {},
                      onTap: () {},
                    ),
                    const SizedBox(height: 8),
                    Builder(
                      builder: (ctx) => Wrap(
                        spacing: 8,
                        children: [
                          RaftArtifactCollectionLayout.versionBadge(ctx, 'v12'),
                          RaftArtifactCollectionLayout.headerCount(
                            ctx,
                            '42 artifacts · 共 42 项',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: raftRackUsageCellWidth,
                      child: RaftRackUsageCell(
                        usage: RaftRackUsage(
                          kind: usageKind,
                          label: 'Claude account: $usedPct% used',
                          text: usageKind == RaftRackUsageKind.step
                              ? 'Sign in'
                              : '$usedPct% used',
                          used: usedPct,
                          warn: usedPct >= 80,
                          attention: true,
                          model: RaftRackModelLine(
                            name: 'Opus VeryLongModelName',
                            text: '$usedPct%',
                            used: usedPct,
                            label: 'Opus: $usedPct%',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    RaftRuntimeDetectionNotice(
                      detection: RaftRuntimeDetection(
                        status: dark
                            ? RaftRuntimeDetectionStatus.pending
                            : RaftRuntimeDetectionStatus.incomplete,
                        unfinishedLabels: dark
                            ? const []
                            : const ['Claude Code', 'Codex CLI', 'Gemini'],
                        reason: RaftRuntimeDetectionReason.deadline,
                      ),
                      canRescan: !dark,
                      rescan: () async {},
                    ),
                  ],
                ),
              ),
            ),
          );
          await t.pump();
          expect(
            t.takeException(),
            isNull,
            reason: 'dark=$dark scale=$scale status=$status kind=$usageKind',
          );
        }
      },
    );
  });

  group('P10 Property-Based Tests (cross-platform icons, safe areas & pixel snap)', () {
    testWidgets(
      'P10: RaftIconViewport preserves strictly square artwork across randomized rectangular slots and icon families',
      (t) async {
        addTearDown(() => t.pumpWidget(const SizedBox()));
        final g = _Gen(1001);
        final families = <Widget Function(double)>[
          (s) => RaftIcon(RaftGlyph.messageSquare, size: s),
          (s) => RaftChatIcon(size: s),
          (s) => RaftDirectMessageIcon(size: s),
          (s) => RaftThreadIcon(size: s),
          (s) => RaftMessageThreadGlyph(size: s),
        ];

        for (var i = 0; i < 20; i++) {
          final slotW = g.doubleIn(6.0, 96.0).roundToDouble();
          final slotH = g.doubleIn(6.0, 96.0).roundToDouble();
          final iconSize = g.doubleIn(8.0, 32.0).roundToDouble();
          final family = g.pick(families);
          final expectedSide = math.min(iconSize, math.min(slotW, slotH));

          await t.pumpWidget(
            MaterialApp(
              home: Center(
                child: SizedBox(
                  key: const ValueKey('slot'),
                  width: slotW,
                  height: slotH,
                  child: family(iconSize),
                ),
              ),
            ),
          );
          final paint = find.descendant(
            of: find.byKey(const ValueKey('slot')),
            matching: find.byType(CustomPaint),
          );
          final paintedSize = t.getSize(paint);
          expect(
            paintedSize.width,
            closeTo(paintedSize.height, 1e-6),
            reason: 'iter=$i slot=${slotW}x$slotH icon=$iconSize not square',
          );
          expect(
            paintedSize.width,
            closeTo(expectedSide, 1e-6),
            reason: 'iter=$i slot=${slotW}x$slotH icon=$iconSize wrong side',
          );
          expect(t.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'P10: safe-area bottom inset ownership, overlay non-double-counting, nav bar luminance contrast, and RaftCssPixelSnap across randomized platforms & insets',
      (t) async {
        addTearDown(() => t.pumpWidget(const SizedBox()));
        final g = _Gen(1002);
        const platforms = TargetPlatform.values;

        for (var i = 0; i < 16; i++) {
          final padBottom = g.doubleIn(0, 40).roundToDouble();
          final imeBottom = g.bit()
              ? 0.0
              : g.doubleIn(120, 340).roundToDouble();
          final padLeft = g.doubleIn(0, 24).roundToDouble();
          final padRight = g.doubleIn(0, 24).roundToDouble();
          final viewPadBottom = math.max(padBottom, 24.0);
          final bg = g.bit()
              ? const Color(0xFF141111)
              : const Color(0xFFFDFBF7);
          final avoidKeyboard = g.bit();
          final avoidSides = g.bit();
          final platform = g.pick(platforms);

          late double gotBottom;
          late double gotOverlay;
          late double gotSystem;
          late EdgeInsets gotScrollPad;

          await t.pumpWidget(
            _app(
              platform: platform,
              padding: EdgeInsets.fromLTRB(padLeft, 0, padRight, padBottom),
              viewInsets: EdgeInsets.only(bottom: imeBottom),
              viewPadding: EdgeInsets.only(bottom: viewPadBottom),
              // Keep viewInsets unconsumed to simulate a viewport overlay host.
              resizeToAvoidBottomInset: false,
              child: Column(
                children: [
                  Builder(
                    builder: (ctx) {
                      gotBottom = raftBottomInset(ctx);
                      gotOverlay = raftOverlayBottomInset(ctx);
                      gotSystem = raftSystemBottomInset(ctx);
                      gotScrollPad = raftScrollPadding(
                        ctx,
                        const EdgeInsets.fromLTRB(12, 8, 12, 16),
                        raftTabBarClearance(),
                      );
                      return const SizedBox.shrink();
                    },
                  ),
                  RaftBottomInsetSurface(
                    color: bg,
                    padding: const EdgeInsets.all(8),
                    avoidKeyboard: avoidKeyboard,
                    avoidSides: avoidSides,
                    child: const Text('Footer'),
                  ),
                  // RaftCssPixelSnap must tolerate normal and zero-scale singular ancestors.
                  const RaftCssPixelSnap(
                    devicePixelRatio: 2,
                    child: SizedBox(width: 24, height: 12),
                  ),
                  Transform.scale(
                    scale: 0,
                    child: const RaftCssPixelSnap(
                      devicePixelRatio: 2,
                      child: SizedBox(width: 24, height: 12),
                    ),
                  ),
                ],
              ),
            ),
          );
          await t.pump();

          expect(gotBottom, padBottom, reason: 'iter=$i');
          expect(
            gotOverlay,
            math.max(padBottom, imeBottom),
            reason: 'iter=$i overlay must max, never sum',
          );
          expect(gotSystem, viewPadBottom, reason: 'iter=$i');
          expect(
            gotScrollPad.bottom,
            16 + raftTabBarClearance() + padBottom,
            reason: 'iter=$i scroll padding',
          );

          final region = t.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
            find.descendant(
              of: find.byType(RaftBottomInsetSurface),
              matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
            ),
          );
          expect(
            region.value.systemNavigationBarIconBrightness,
            bg.computeLuminance() < 0.5 ? Brightness.light : Brightness.dark,
            reason: 'iter=$i nav icon contrast',
          );

          final padWidget = t.widget<Padding>(
            find.descendant(
              of: find.byType(RaftBottomInsetSurface),
              matching: find.byType(Padding),
            ),
          );
          final resolved = padWidget.padding as EdgeInsets;
          expect(
            resolved.bottom,
            8 + (avoidKeyboard ? math.max(padBottom, imeBottom) : padBottom),
          );
          expect(resolved.left, 8 + (avoidSides ? padLeft : 0));
          expect(resolved.right, 8 + (avoidSides ? padRight : 0));
          expect(t.takeException(), isNull);
        }
      },
    );
  });

  group('Fixed raft_ui counterexample guards (invariants HOLD)', () {
    test('CE-UI-1 [FIXED]: RaftMarkdownFormat.linePrefix anchors strictly at line start across mid-line prefixes, bullets, quotes, tasks, ordered lists, and multi-line selections', () {
      // Exact original counterexample: mid-line `- ` must not be treated as a prefix.
      const value = TextEditingValue(
        text: 'item - detail',
        selection: TextSelection.collapsed(offset: 4),
      );
      final prefixed = RaftMarkdownFormat.linePrefix(value, '- ');
      expect(prefixed.text, '- item - detail');
      expect(
        prefixed.selection,
        const TextSelection(baseOffset: 0, extentOffset: 15),
      );
      final unprefixed = RaftMarkdownFormat.linePrefix(prefixed, '- ');
      expect(unprefixed.text, 'item - detail');

      // Randomized property coverage across prefixes, ordered lists, and multi-line selections.
      const prefixes = ['- ', '> ', '- [ ] ', '* '];
      const words = ['alpha', 'beta', 'item', 'detail', '中文', 'note'];

      for (var seed = 1; seed <= 200; seed++) {
        final g = _Gen(seed + 20000);
        final ordered = g.intIn(0, 4) == 0;
        final prefix = ordered ? '1. ' : g.pick(prefixes);
        final midToken = ordered ? '${g.intIn(1, 9)}. ' : prefix;
        final lineCount = g.intIn(1, 5);
        final allAlreadyPrefixed = g.intIn(0, 3) == 0;

        final lines = <String>[];
        for (var i = 0; i < lineCount; i++) {
          final left = g.pick(words);
          final right = g.pick(words);
          // Deliberately embed the prefix mid-line on most lines.
          final body = g.intIn(0, 3) != 0
              ? '$left $midToken$right'
              : '$left $right';
          final leading = allAlreadyPrefixed
              ? (ordered ? '${i + 1}. ' : prefix)
              : (g.intIn(0, 4) == 0 ? (ordered ? '${i + 1}. ' : prefix) : '');
          lines.add('$leading$body');
        }

        final text = lines.join('\n');
        final a = g.intIn(0, text.length);
        final b = g.intIn(0, text.length);
        final sel = TextSelection(
          baseOffset: math.min(a, b),
          extentOffset: math.max(a, b),
        );
        final v = TextEditingValue(text: text, selection: sel);

        // Determine the exact selected line slice using the same boundary semantics.
        final lineStart = sel.start == 0
            ? 0
            : text.lastIndexOf('\n', sel.start - 1) + 1;
        final last = !sel.isCollapsed && text[sel.end - 1] == '\n'
            ? sel.end - 1
            : sel.end;
        var lineEnd = text.indexOf('\n', last);
        if (lineEnd < 0) lineEnd = text.length;

        final beforeBlock = text.substring(0, lineStart);
        final selectedLines = text.substring(lineStart, lineEnd).split('\n');
        final afterBlock = text.substring(lineEnd);
        final anchored = ordered
            ? RegExp(r'^\d+\. ')
            : RegExp('^${RegExp.escape(prefix)}');
        final everySelectedStartsWithMarker = selectedLines.every(
          anchored.hasMatch,
        );

        final expectedLines = [
          for (final (i, l) in selectedLines.indexed)
            everySelectedStartsWithMarker
                ? l.replaceFirst(anchored, '')
                : '${ordered ? '${i + 1}. ' : prefix}$l',
        ];
        final expectedOut = expectedLines.join('\n');
        final expectedText = '$beforeBlock$expectedOut$afterBlock';

        final out = RaftMarkdownFormat.linePrefix(v, prefix, ordered: ordered);
        expect(
          out.text,
          expectedText,
          reason:
              'seed=$seed ordered=$ordered prefix="$prefix" sel=$sel text="$text"',
        );
        expect(out.selection.isValid, isTrue);
        expect(out.selection.start, lineStart);
        expect(out.selection.end, lineStart + expectedOut.length);

        // Round-trip involution whenever we just added prefixes to lines that
        // were not already all prefixed.
        if (!everySelectedStartsWithMarker) {
          final toggledBack = RaftMarkdownFormat.linePrefix(
            out,
            prefix,
            ordered: ordered,
          );
          expect(
            toggledBack.text,
            v.text,
            reason:
                'seed=$seed ordered=$ordered prefix="$prefix" round-trip failed',
          );
        }
      }
    });
  });
}
