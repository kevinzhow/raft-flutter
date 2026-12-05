import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:raft_lints/src/preview_location.dart';
import 'package:test/test.dart';

/// The rules this check reports for the file at [path].
List<String> findings(String path, String source) {
  final unit = parseString(content: source, throwIfDiagnostics: false).unit;
  final rules = <String>[];
  checkPreviewLocation(unit, (rule, node) => rules.add(rule), path: path);
  return rules;
}

/// A preview catalog: the preview package and an `@RaftPreviews` function.
const catalog = '''
import 'package:flutter/material.dart';
import 'package:raft_previews/previews.dart';

@RaftPreviews('Quote chip')
Widget quoteChipPreview() => const Placeholder();
''';

void main() {
  test('a preview catalog under a shipped lib/ is reported', () {
    expect(
      findings(
        'packages/raft_ui/lib/composer_quote_chip_previews.dart',
        catalog,
      ),
      [previewInLibRule],
    );
    expect(
      findings('apps/raft_flutter/lib/design_system_previews.dart', catalog),
      [previewInLibRule],
    );
  });

  test('the same file inside either preview package is fine', () {
    expect(
      findings(
        'packages/raft_previews/lib/ui/composer_quote_chip_previews.dart',
        catalog,
      ),
      isEmpty,
    );
    expect(
      findings(
        'packages/raft_app_previews/lib/public_appearance_previews.dart',
        catalog,
      ),
      isEmpty,
    );
    expect(
      findings(
        r'C:\src\raft-flutter\packages\raft_previews\lib\ui\quote_previews.dart',
        catalog,
      ),
      isEmpty,
    );
  });

  test('a shipped lib/ file importing the preview annotations is reported', () {
    const source = '''
import 'package:flutter/widgets.dart';
import 'package:flutter/widget_previews.dart';

@Preview(name: 'Thumbnail')
Widget previewThumbnail() => const Placeholder();
''';
    expect(
      findings(
        'packages/raft_ui/lib/src/attachment_unavailable_thumbnail.dart',
        source,
      ),
      [previewInLibRule],
    );
  });

  test('a shipped lib/ file importing either preview package is reported', () {
    const source = '''
import 'package:flutter/widgets.dart';
import 'package:raft_previews/ui/button_previews.dart';

Widget sample() => buttonsPreview();
''';
    expect(findings('packages/raft_ui/lib/src/sample.dart', source), [
      previewInLibRule,
    ]);
    // The pre-filter tokens must cover this name too: it does not contain
    // "raft_previews".
    const appSource = '''
import 'package:flutter/widgets.dart';
import 'package:raft_app_previews/public_appearance_previews.dart';

Widget sample() => publicAppearanceReferencePreview();
''';
    expect(mayHavePreviewCode(appSource), isTrue);
    expect(findings('apps/raft_flutter/lib/features/sample.dart', appSource), [
      previewInLibRule,
    ]);
  });

  test('a shipped lib/ file exporting the preview package is reported', () {
    const source = '''
import 'package:flutter/widgets.dart';

export 'package:raft_previews/ui/button_previews.dart';
''';
    expect(findings('apps/raft_flutter/lib/features/sample.dart', source), [
      previewInLibRule,
    ]);
  });

  test('a preview annotation alone is reported', () {
    const source = '''
import 'package:flutter/material.dart';

@RaftPreviews('Quote chip')
Widget quoteChipPreview() => const Placeholder();

@RaftPreviews('Quote chip, compact')
Widget compactQuoteChipPreview() => const Placeholder();
''';
    expect(findings('packages/raft_ui/lib/src/quote_chip.dart', source), [
      previewInLibRule,
    ]);
  });

  test('a preview fixture file is reported by its name alone', () {
    const source = '''
import 'package:flutter/material.dart';

Widget sampleRow() => const Placeholder();
''';
    expect(findings('packages/raft_ui/lib/button_previews.dart', source), [
      previewInLibRule,
    ]);
    expect(findings('packages/raft_ui/lib/src/button.dart', source), isEmpty);
  });

  test('preview code outside any lib/ is fine', () {
    expect(
      findings('packages/raft_ui/test/previews/button_previews.dart', catalog),
      isEmpty,
    );
    expect(
      findings('tool/performance/activity_preview.dart', catalog),
      isEmpty,
    );
  });

  test('shipped lib/ code that only renders a preview surface is fine', () {
    const source = '''
import 'package:flutter/widgets.dart';

/// Opens the document preview.
Widget documentPreview() => const Placeholder();
''';
    expect(
      findings('packages/raft_ui/lib/src/document_preview.dart', source),
      isEmpty,
    );
    expect(
      findings(
        'apps/raft_flutter/lib/features/attachment_preview_dialog.dart',
        source,
      ),
      isEmpty,
    );
  });

  test('the onboarding panes keep their historical name', () {
    const source = '''
import 'package:flutter/material.dart';

class RaftOnboardingDotPane extends StatelessWidget {
  const RaftOnboardingDotPane({super.key});

  @override
  Widget build(BuildContext context) => const Placeholder();
}
''';
    expect(
      findings('packages/raft_ui/lib/src/onboarding_previews.dart', source),
      isEmpty,
    );
    // Only the name is exempt: real preview code there is still reported.
    expect(
      findings('packages/raft_ui/lib/src/onboarding_previews.dart', catalog),
      [previewInLibRule],
    );
  });
}
