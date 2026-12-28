import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

Widget _host(
  GlobalKey shotKey,
  Widget child, {
  bool dark = false,
  double width = 760,
  TextDirection textDirection = TextDirection.ltr,
}) => MaterialApp(
  theme: raftTheme(dark: dark),
  home: Directionality(
    textDirection: textDirection,
    child: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: RepaintBoundary(
          key: shotKey,
          child: ColoredBox(
            color: dark ? const Color(0xFF141413) : Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: width),
                child: child,
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

Future<void> _loadFonts(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final name in const [
      'SpaceGrotesk',
      'SpaceMono',
      'HankenGrotesk',
      'Geist',
      'GeistMono',
      'Inter',
    ]) {
      ByteData data;
      try {
        data = await rootBundle.load('packages/raft_ui/assets/fonts/$name.ttf');
      } on FlutterError {
        data = await rootBundle.load('assets/fonts/$name.ttf');
      }
      await (FontLoader(
        'packages/raft_ui/$name',
      )..addFont(Future.value(data))).load();
    }
  });
}

List<RenderParagraph> _paragraphs(GlobalKey shotKey) {
  final out = <RenderParagraph>[];
  void visit(RenderObject o) {
    if (o is RenderParagraph) out.add(o);
    o.visitChildren(visit);
  }

  visit(shotKey.currentContext!.findRenderObject()!);
  return out;
}

Rect _rectOf(GlobalKey shotKey, String snippet) {
  for (final p in _paragraphs(shotKey)) {
    final text = p.text.toPlainText();
    final at = text.indexOf(snippet);
    if (at < 0) continue;
    final boxes = p.getBoxesForSelection(
      TextSelection(baseOffset: at, extentOffset: at + snippet.length),
    );
    final origin = p.localToGlobal(Offset.zero);
    return boxes
        .map((b) => b.toRect().shift(origin))
        .reduce((a, b) => a.expandToInclude(b));
  }
  throw StateError('no paragraph shows "$snippet"');
}

Future<(ui.Image, ByteData)> _frame(
  WidgetTester tester,
  GlobalKey shotKey, {
  double pixelRatio = 2,
}) async {
  final boundary =
      shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = (await tester.runAsync(
    () => boundary.toImage(pixelRatio: pixelRatio),
  ))!;
  final data = (await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  ))!;
  addTearDown(image.dispose);
  return (image, data);
}

bool _pixelChanged(ui.Image img, ByteData a, ByteData b, int x, int y) {
  final i = (y * img.width + x) * 4;
  for (var c = 0; c < 3; c++) {
    if ((a.getUint8(i + c) - b.getUint8(i + c)).abs() > 6) return true;
  }
  return false;
}

({int minY, int maxY, int gapColumns}) _selectionBand(
  ui.Image img,
  ByteData before,
  ByteData after, {
  required double left,
  required double right,
  required double top,
  required double bottom,
  double pixelRatio = 2,
}) {
  final x0 = (left * pixelRatio).ceil().clamp(0, img.width);
  final x1 = (right * pixelRatio).floor().clamp(0, img.width);
  final y0 = (top * pixelRatio).floor().clamp(0, img.height);
  final y1 = (bottom * pixelRatio).ceil().clamp(0, img.height);
  var minY = img.height;
  var maxY = -1;
  var gapColumns = 0;
  for (var x = x0; x < x1; x++) {
    var columnHit = false;
    for (var y = y0; y < y1; y++) {
      if (_pixelChanged(img, before, after, x, y)) {
        columnHit = true;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
    if (!columnHit) gapColumns++;
  }
  return (minY: minY, maxY: maxY, gapColumns: gapColumns);
}

Future<void> _drag(WidgetTester tester, Offset from, Offset to) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump();
  }
  final g = await tester.startGesture(from, kind: PointerDeviceKind.mouse);
  await tester.pump();
  await g.moveTo(to, timeStamp: const Duration(milliseconds: 100));
  await tester.pump();
  await g.moveTo(to + const Offset(1, 1));
  await tester.pump();
  await g.up();
  await tester.pump();
}

Future<String?> _copied(WidgetTester tester) async {
  String? text;
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        text = (call.arguments as Map)['text'] as String?;
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  final modifier = defaultTargetPlatform == TargetPlatform.macOS
      ? LogicalKeyboardKey.metaLeft
      : LogicalKeyboardKey.controlLeft;
  await tester.sendKeyDownEvent(modifier);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
  await tester.sendKeyUpEvent(modifier);
  await tester.pump();
  return text;
}

void _testOnLinux(String name, Future<void> Function(WidgetTester) body) =>
    testWidgets(name, (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      try {
        await body(tester);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

void main() {
  for (final dark in const [false, true]) {
    final mode = dark ? 'dark' : 'light';
    _testOnLinux('selection across bold, regular, and inline code has zero horizontal gaps '
        'and uniform vertical highlight height ($mode)', (tester) async {
      tester.view.physicalSize = const Size(1640, 600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      await _loadFonts(tester);
      final shotKey = GlobalKey();
      const markdown =
          '**Bold prefix** `SelectableText` regular middle `EditableText` tail';
      await tester.pumpWidget(
        _host(
          shotKey,
          const RaftMessageBody(content: markdown, mountedMessage: true),
          dark: dark,
        ),
      );
      await tester.pumpAndSettle();

      final fills = [
        for (final e in find.byType(RaftUnderlines).evaluate())
          ...((e.renderObject as dynamic).debugBackgrounds as List),
      ];
      expect(fills, hasLength(2));
      final codeRect = _rectOf(shotKey, 'SelectableText');
      final firstFill = fills.first.rect as Rect;
      expect(firstFill.width, closeTo(codeRect.width + 8, 1.5));
      expect(fills.first.radius, 4);

      final (img, before) = await _frame(tester, shotKey);
      final boldRect = _rectOf(shotKey, 'Bold prefix');
      final regularRect = _rectOf(shotKey, 'regular middle');
      final code2Rect = _rectOf(shotKey, 'EditableText');
      final tailRect = _rectOf(shotKey, 'tail');

      expect((boldRect.center.dy - tailRect.center.dy).abs(), lessThan(4));

      await _drag(
        tester,
        Offset(boldRect.left + 1, boldRect.center.dy),
        Offset(tailRect.right - 1, tailRect.center.dy),
      );
      final (_, after) = await _frame(tester, shotKey);

      final copied = await _copied(tester);
      expect(
        copied,
        'Bold prefix SelectableText regular middle EditableText tail',
      );
      expect(copied, isNot(contains('\uFFFC')));

      final lineTop = boldRect.top - 8;
      final lineBottom = boldRect.bottom + 8;

      final fullSpan = _selectionBand(
        img,
        before,
        after,
        left: boldRect.left + 2,
        right: tailRect.right - 2,
        top: lineTop,
        bottom: lineBottom,
      );
      final boldBand = _selectionBand(
        img,
        before,
        after,
        left: boldRect.left + 2,
        right: boldRect.right - 2,
        top: lineTop,
        bottom: lineBottom,
      );
      final codeBand = _selectionBand(
        img,
        before,
        after,
        left: codeRect.left + 2,
        right: codeRect.right - 2,
        top: lineTop,
        bottom: lineBottom,
      );
      final regularBand = _selectionBand(
        img,
        before,
        after,
        left: regularRect.left + 2,
        right: regularRect.right - 2,
        top: lineTop,
        bottom: lineBottom,
      );
      final code2Band = _selectionBand(
        img,
        before,
        after,
        left: code2Rect.left + 2,
        right: code2Rect.right - 2,
        top: lineTop,
        bottom: lineBottom,
      );

      expect(
        fullSpan.gapColumns,
        0,
        reason:
            'Expected 0 unpainted gap columns across inline code padding ($mode), '
            'got ${fullSpan.gapColumns}; bands: bold=[${boldBand.minY}..${boldBand.maxY}], '
            'code1=[${codeBand.minY}..${codeBand.maxY}], '
            'regular=[${regularBand.minY}..${regularBand.maxY}], '
            'code2=[${code2Band.minY}..${code2Band.maxY}]',
      );
      expect(codeBand.minY, equals(boldBand.minY));
      expect(codeBand.maxY, equals(boldBand.maxY));
      expect(regularBand.minY, equals(boldBand.minY));
      expect(regularBand.maxY, equals(boldBand.maxY));
      expect(code2Band.minY, equals(boldBand.minY));
      expect(code2Band.maxY, equals(boldBand.maxY));
    });
  }

  _testOnLinux('partial selection entering and leaving inline code bridges only crossed padding '
      'and keeps copied text exact', (tester) async {
    tester.view.physicalSize = const Size(1640, 600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await _loadFonts(tester);
    final shotKey = GlobalKey();
    const markdown = 'Before `SelectableText` after';
    await tester.pumpWidget(
      _host(
        shotKey,
        const RaftMessageBody(content: markdown, mountedMessage: true),
      ),
    );
    await tester.pumpAndSettle();

    final (img, before) = await _frame(tester, shotKey);
    final beforeRect = _rectOf(shotKey, 'Before');
    final selectRect = _rectOf(shotKey, 'Select');
    final textRect = _rectOf(shotKey, 'Text');
    final afterRect = _rectOf(shotKey, 'after');

    await _drag(
      tester,
      Offset(beforeRect.left + 1, beforeRect.center.dy),
      Offset(selectRect.right - 1, selectRect.center.dy),
    );
    final (_, afterLeft) = await _frame(tester, shotKey);
    expect(await _copied(tester), 'Before Select');
    final leftBridge = _selectionBand(
      img,
      before,
      afterLeft,
      left: beforeRect.left + 2,
      right: selectRect.right - 2,
      top: beforeRect.top - 8,
      bottom: beforeRect.bottom + 8,
    );
    expect(leftBridge.gapColumns, 0);
    final rightPadUnselected = _selectionBand(
      img,
      before,
      afterLeft,
      left: textRect.right + 1,
      right: textRect.right + 3.5,
      top: beforeRect.top - 8,
      bottom: beforeRect.bottom + 8,
    );
    expect(rightPadUnselected.maxY, -1);

    await _drag(
      tester,
      Offset(textRect.left + 1, textRect.center.dy),
      Offset(afterRect.right - 1, afterRect.center.dy),
    );
    final (_, afterRight) = await _frame(tester, shotKey);
    expect(await _copied(tester), 'Text after');
    final rightBridge = _selectionBand(
      img,
      before,
      afterRight,
      left: textRect.left + 2,
      right: afterRect.right - 2,
      top: beforeRect.top - 8,
      bottom: beforeRect.bottom + 8,
    );
    expect(rightBridge.gapColumns, 0);
  });

  _testOnLinux(
    'adjacent inline codes and multi-line wrapped inline code stay continuous '
    'with uniform height per line',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      await _loadFonts(tester);
      final shotKey = GlobalKey();
      const markdown =
          'Run `alpha`/`beta` and `long_wrapped_identifier_segment` end';
      await tester.pumpWidget(
        _host(
          shotKey,
          const RaftMessageBody(content: markdown, mountedMessage: true),
          width: 240,
        ),
      );
      await tester.pumpAndSettle();

      final (img, before) = await _frame(tester, shotKey);
      final runRect = _rectOf(shotKey, 'Run');
      final betaRect = _rectOf(shotKey, 'beta');
      final segRect = _rectOf(shotKey, 'segment');
      final endRect = _rectOf(shotKey, 'end');

      await _drag(
        tester,
        Offset(runRect.left + 1, runRect.center.dy),
        Offset(endRect.right + 4, endRect.center.dy),
      );
      final (_, after) = await _frame(tester, shotKey);

      final copied = await _copied(tester);
      expect(copied, 'Run alpha/beta and long_wrapped_identifier_segment end');
      expect(copied, isNot(contains('\uFFFC')));

      final firstLine = _selectionBand(
        img,
        before,
        after,
        left: runRect.left + 2,
        right: betaRect.right - 2,
        top: runRect.top - 8,
        bottom: runRect.bottom + 8,
      );
      expect(firstLine.gapColumns, 0);

      final tailLine = _selectionBand(
        img,
        before,
        after,
        left: segRect.left + 2,
        right: endRect.right - 2,
        top: endRect.top - 8,
        bottom: endRect.bottom + 8,
      );
      expect(tailLine.gapColumns, 0);
    },
  );

  _testOnLinux('inline refs and channel chips keep continuous selection across inline code '
      'while chip highlights remain visible', (tester) async {
    tester.view.physicalSize = const Size(1640, 600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await _loadFonts(tester);
    final shotKey = GlobalKey();
    const refs = [
      RaftTextReference(text: '@Cindy', href: 'raft-ref://mention/user/cindy'),
      RaftTextReference(text: '#general', href: 'raft-ref://channel/general'),
    ];
    RaftReferenceAppearance? appearance(String href) => href.contains('mention')
        ? const RaftReferenceAppearance(RaftReferenceKind.mention)
        : const RaftReferenceAppearance(RaftReferenceKind.channel);

    await tester.pumpWidget(
      _host(
        shotKey,
        RaftMessageBody(
          content: 'Check @Cindy in #general with `code` now',
          references: refs,
          referenceAppearance: appearance,
          mountedMessage: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final (img, before) = await _frame(tester, shotKey);
    final checkRect = _rectOf(shotKey, 'Check');
    final mentionRect = _rectOf(shotKey, '@Cindy');
    final channelRect = _rectOf(shotKey, '#general');
    final withRect = _rectOf(shotKey, 'with');
    final codeRect = _rectOf(shotKey, 'code');
    final nowRect = _rectOf(shotKey, 'now');

    await _drag(
      tester,
      Offset(checkRect.left + 1, checkRect.center.dy),
      Offset(nowRect.right - 1, nowRect.center.dy),
    );
    final (_, after) = await _frame(tester, shotKey);

    expect(await _copied(tester), 'Check @Cindy in #general with code now');

    final codeZone = _selectionBand(
      img,
      before,
      after,
      left: withRect.left + 2,
      right: nowRect.right - 2,
      top: withRect.top - 8,
      bottom: withRect.bottom + 8,
    );
    expect(codeZone.gapColumns, 0);

    final mentionBand = _selectionBand(
      img,
      before,
      after,
      left: mentionRect.left + 2,
      right: mentionRect.right - 2,
      top: checkRect.top - 8,
      bottom: checkRect.bottom + 8,
    );
    final channelBand = _selectionBand(
      img,
      before,
      after,
      left: channelRect.left + 2,
      right: channelRect.right - 2,
      top: checkRect.top - 8,
      bottom: checkRect.bottom + 8,
    );
    final codeBand = _selectionBand(
      img,
      before,
      after,
      left: codeRect.left + 2,
      right: codeRect.right - 2,
      top: checkRect.top - 8,
      bottom: checkRect.bottom + 8,
    );
    final checkBand = _selectionBand(
      img,
      before,
      after,
      left: checkRect.left + 2,
      right: checkRect.right - 2,
      top: checkRect.top - 8,
      bottom: checkRect.bottom + 8,
    );
    expect(mentionBand.gapColumns, 0);
    expect(channelBand.gapColumns, 0);
    expect(mentionBand.minY, equals(checkBand.minY));
    expect(mentionBand.maxY, equals(checkBand.maxY));
    expect(codeBand.minY, equals(checkBand.minY));
    expect(codeBand.maxY, equals(checkBand.maxY));
  });

  _testOnLinux(
    'mixed inline code, bold, and regular runs on the same line share uniform '
    'vertical highlight height',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      await _loadFonts(tester);
      final shotKey = GlobalKey();
      await tester.pumpWidget(
        _host(
          shotKey,
          const RaftMessageBody(
            content: 'Regular `code` and **bold** words',
            mountedMessage: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final (img, before) = await _frame(tester, shotKey);
      final regRect = _rectOf(shotKey, 'Regular');
      final codeRect = _rectOf(shotKey, 'code');
      final boldRect = _rectOf(shotKey, 'bold');
      final wordsRect = _rectOf(shotKey, 'words');

      await _drag(
        tester,
        Offset(wordsRect.right - 1, wordsRect.center.dy),
        Offset(regRect.left + 1, regRect.center.dy),
      );
      final (_, after) = await _frame(tester, shotKey);

      expect(await _copied(tester), 'Regular code and bold words');

      final lineTop = regRect.top - 8;
      final lineBottom = regRect.bottom + 8;
      final regBand = _selectionBand(
        img,
        before,
        after,
        left: regRect.left + 2,
        right: regRect.right - 2,
        top: lineTop,
        bottom: lineBottom,
      );
      final codeBand = _selectionBand(
        img,
        before,
        after,
        left: codeRect.left + 2,
        right: codeRect.right - 2,
        top: lineTop,
        bottom: lineBottom,
      );
      final boldBand = _selectionBand(
        img,
        before,
        after,
        left: boldRect.left + 2,
        right: boldRect.right - 2,
        top: lineTop,
        bottom: lineBottom,
      );

      expect(codeBand.maxY, equals(regBand.maxY));
      expect(codeBand.minY, equals(regBand.minY));
      expect(boldBand.minY, equals(regBand.minY));
      expect(boldBand.maxY, equals(regBand.maxY));
    },
  );

  _testOnLinux(
    'plain mixed font sizes and zero-height spacers in RaftSelectableParagraph '
    'paint continuous uniform-height highlights',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      await _loadFonts(tester);
      final shotKey = GlobalKey();
      await tester.pumpWidget(
        _host(
          shotKey,
          const RaftSelectionArea(
            child: RaftSelectableParagraph(
              text: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'LargeBold',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    WidgetSpan(child: SizedBox(width: 2)),
                    TextSpan(
                      text: 'matched',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    WidgetSpan(child: SizedBox(width: 2)),
                    TextSpan(
                      text: 'small regular',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final (img, before) = await _frame(tester, shotKey);
      final largeRect = _rectOf(shotKey, 'LargeBold');
      final smallRect = _rectOf(shotKey, 'small regular');

      await _drag(
        tester,
        Offset(largeRect.left + 1, largeRect.center.dy),
        Offset(smallRect.right - 1, smallRect.center.dy),
      );
      final (_, after) = await _frame(tester, shotKey);

      expect(await _copied(tester), 'LargeBoldmatchedsmall regular');

      final lineTop = largeRect.top - 8;
      final lineBottom = largeRect.bottom + 8;
      final fullBand = _selectionBand(
        img,
        before,
        after,
        left: largeRect.left + 2,
        right: smallRect.right - 2,
        top: lineTop,
        bottom: lineBottom,
      );
      final largeBand = _selectionBand(
        img,
        before,
        after,
        left: largeRect.left + 2,
        right: largeRect.right - 2,
        top: lineTop,
        bottom: lineBottom,
      );
      final smallBand = _selectionBand(
        img,
        before,
        after,
        left: smallRect.left + 2,
        right: smallRect.right - 2,
        top: lineTop,
        bottom: lineBottom,
      );
      expect(fullBand.gapColumns, 0);
      expect(smallBand.minY, equals(largeBand.minY));
      expect(smallBand.maxY, equals(largeBand.maxY));
    },
  );

  _testOnLinux(
    'RTL paragraph with inline code bridges both 4px padding slots without gaps',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      await _loadFonts(tester);
      final shotKey = GlobalKey();
      await tester.pumpWidget(
        _host(
          shotKey,
          const RaftMessageBody(
            content: 'مرحبا `code` عالم',
            mountedMessage: true,
          ),
          textDirection: TextDirection.rtl,
        ),
      );
      await tester.pumpAndSettle();

      final (img, before) = await _frame(tester, shotKey);
      final firstRect = _rectOf(shotKey, 'مرحبا');
      final codeRect = _rectOf(shotKey, 'code');
      final lastRect = _rectOf(shotKey, 'عالم');

      final leftEdge = [
        firstRect.left,
        codeRect.left,
        lastRect.left,
      ].reduce((a, b) => a < b ? a : b);
      final rightEdge = [
        firstRect.right,
        codeRect.right,
        lastRect.right,
      ].reduce((a, b) => a > b ? a : b);

      for (var i = 0; i < 8; i++) {
        await tester.pump();
      }
      await tester.tapAt(codeRect.center);
      await tester.pump();
      final region = tester.state<SelectableRegionState>(
        find.byType(SelectableRegion),
      );
      region.selectAll();
      await tester.pump();
      final (_, after) = await _frame(tester, shotKey);

      final copied = await _copied(tester);
      expect(copied, contains('code'));
      expect(copied, contains('مرحبا'));
      expect(copied, contains('عالم'));

      final fullSpan = _selectionBand(
        img,
        before,
        after,
        left: leftEdge + 2,
        right: rightEdge - 2,
        top: codeRect.top - 8,
        bottom: codeRect.bottom + 8,
      );
      expect(fullSpan.gapColumns, 0);
    },
  );
}
