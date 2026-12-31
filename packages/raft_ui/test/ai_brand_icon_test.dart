import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

void main() {
  test('runtime ids resolve to their brand mark', () {
    expect(runtimeBrandIconId('claude'), 'claude-code');
    expect(runtimeBrandIconId(' builtin '), 'pi');
    expect(runtimeBrandIconId('kimi-sdk'), 'kimi-code');
    expect(runtimeBrandIconId('unknown'), isNull);
    expect(runtimeMarkGroupKey('pi-sdk'), 'pi');
    expect(runtimeMarkGroupKey('bottega'), 'bottega');
  });

  test('model ids resolve by family, vendor slug and fallbacks', () {
    expect(modelVendorIconId('claude-sonnet-4-6'), 'claude');
    expect(modelVendorIconId('gpt-5.4'), 'openai');
    expect(modelVendorIconId('opus[1m]'), 'claude');
    expect(modelVendorIconId('sonnet[1m]'), 'claude');
    expect(
      modelVendorIconId('openrouter/anthropic/claude-sonnet-4-6'),
      'claude',
    );
    expect(modelVendorIconId('openrouter/openai/custom-id'), 'openai');
    expect(
      modelVendorIconId('custom-model', label: 'Claude Opus 4.6'),
      'claude',
    );
    expect(modelVendorIconId('custom-model', group: 'DeepSeek'), 'deepseek');
    expect(modelVendorIconId('default'), isNull);
    expect(modelVendorIconId(''), isNull);
  });

  testWidgets('a brand mark paints its bundled SVG', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: AiBrandIcon(iconId: 'openai', color: Color(0xFF000000)),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(SvgPicture), findsOneWidget);
  });

  testWidgets(
    'runtime fallback draws the terminal glyph when there is no logo',
    (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: RuntimeBrandIcon(
            runtimeId: 'bottega',
            color: Color(0xFF000000),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(RaftIcon), findsOneWidget);
    },
  );
}
