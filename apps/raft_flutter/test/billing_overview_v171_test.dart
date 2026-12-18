import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/billing_info.dart';
import 'package:raft_flutter/features/billing_overview.dart';
import 'package:raft_flutter/features/billing_overview_model.dart';
import 'package:raft_ui/raft_ui.dart';

Widget _mount(
  BillingOverviewModel model, {
  String serverName = 'Acme',
  String? downgradedAt,
  Locale locale = const Locale('en'),
}) => MaterialApp(
  theme: raftTheme(),
  locale: locale,
  supportedLocales: const [Locale('en'), Locale('zh')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: Scaffold(
    body: SingleChildScrollView(
      child: BillingOverview(
        model: model,
        serverName: serverName,
        downgradedAt: downgradedAt,
        afterUsage: null,
        paymentMethod: null,
        onOpenWeb: ({gate}) {},
        onCompare: () {},
        onRetry: () {},
      ),
    ),
  ),
);

void main() {
  test('billingControls honors stripePortal except for internal plans', () {
    final canceledWithPortal = billingControls(
      source: 'server',
      plan: 'free',
      subscriptionStatus: 'canceled',
      stripePortal: true,
    );
    expect(canceledWithPortal.canOpenPortal, isTrue);
    expect(canceledWithPortal.canCheckout, isTrue);

    final prepaidWithPortal = billingControls(
      source: 'prepaid',
      plan: 'pro',
      stripePortal: true,
    );
    expect(prepaidWithPortal.canOpenPortal, isTrue);
    expect(prepaidWithPortal.canCheckout, isFalse);

    final appsumoWithPortal = billingControls(
      source: 'appsumo',
      plan: 'pro',
      stripePortal: true,
    );
    expect(appsumoWithPortal.canOpenPortal, isFalse);

    final founderWithPortal = billingControls(
      source: 'server',
      plan: 'founder',
      stripePortal: true,
    );
    expect(founderWithPortal.canOpenPortal, isFalse);
  });

  testWidgets(
    'AppSumo unlimited allowances render unlimited description and Storage meter uses usedBytes + reservedBytes without reset date',
    (tester) async {
      final info = BillingInfo.fromJson({
        'plan': 'pro',
        'source': 'appsumo',
        'stripeConfigured': true,
        'permissions': {'canManageBilling': true},
        'usage': {'humans': 4, 'agents': 12},
        'appsumo': {
          'tier': 3,
          'maxHumans': -1,
          'maxAgents': -1,
          'maxHostedJointChannels': 5,
          'hostedJointChannels': 2,
        },
        'fileUploadQuota': {
          'month': '2026-04',
          'limited': true,
          'limitBytes': 1024 * 1024 * 1024,
          'remainingBytes': 900 * 1024 * 1024,
          'usedBytes': 250 * 1024 * 1024,
          'reservedBytes': 50 * 1024 * 1024,
        },
      });
      final model = BillingOverviewModel(
        serverPlan: 'pro',
        billing: info,
        usageAgents: 12,
        now: DateTime.utc(2026, 4, 15),
        prepaidEnabled: false,
      );

      await tester.pumpWidget(_mount(model));
      await tester.pumpAndSettle();

      expect(find.text('4 used · Unlimited'), findsOneWidget);
      expect(find.text('12 used · Unlimited'), findsOneWidget);
      expect(find.text('2 of 5 used'), findsOneWidget);
      expect(find.textContaining('-1'), findsNothing);

      expect(find.text('Storage'), findsOneWidget);
      expect(find.text('File uploads this month'), findsNothing);
      expect(find.text('300 MB of 1 GB used'), findsOneWidget);
      expect(find.textContaining('resets'), findsNothing);
      expect(
        find.byKey(const ValueKey('billing-upload-includes')),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Free plan shows stripePortal button, downgrade 2nd paragraph, upload footnote, ordered Pro benefits and external-channels popover',
    (tester) async {
      final info = BillingInfo.fromJson({
        'plan': 'free',
        'source': 'server',
        'stripeConfigured': true,
        'stripePortal': true,
        'permissions': {'canManageBilling': true},
        'usage': {'humans': 2, 'agents': 3, 'universalSeats': 2.3},
        'fileUploadQuota': {
          'month': '2026-04',
          'limited': true,
          'limitBytes': 100 * 1024 * 1024,
          'remainingBytes': 60 * 1024 * 1024,
        },
      });
      final now = DateTime.utc(2026, 4, 15);
      final model = BillingOverviewModel(
        serverPlan: 'free',
        billing: info,
        usageAgents: 3,
        now: now,
        prepaidEnabled: false,
      );

      await tester.pumpWidget(
        _mount(
          model,
          downgradedAt: DateTime.utc(2026, 4, 13).toIso8601String(),
        ),
      );
      await tester.pumpAndSettle();

      // stripePortal exposes Manage in Stripe even after returning to Free.
      expect(
        find.byKey(const ValueKey('billing-manage-stripe')),
        findsOneWidget,
      );
      // Downgrade banner includes the 2nd Free limits paragraph.
      expect(
        find.byKey(const ValueKey('billing-downgraded-limits')),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'On Free, file uploads are limited to 100 MB a month and 50 MB per file',
        ),
        findsOneWidget,
      );
      // Upload meter footnote present.
      expect(
        find.byKey(const ValueKey('billing-upload-includes')),
        findsOneWidget,
      );
      // Pro benefits order: history -> files -> joint -> migration.
      final jointTop = tester
          .getTopLeft(
            find.byKey(const ValueKey('billing-upgrade-benefit-joint')),
          )
          .dy;
      final migrationTop = tester
          .getTopLeft(
            find.byKey(const ValueKey('billing-upgrade-benefit-migration')),
          )
          .dy;
      expect(jointTop, lessThanOrEqualTo(migrationTop));
      expect(
        find.textContaining('No monthly file limit, 200\u00A0MB per file'),
        findsOneWidget,
      );
      expect(find.text('Unlimited external channels'), findsOneWidget);
      expect(find.text('Move agents between computers'), findsOneWidget);

      // Tapping external-channels info button opens popover with explanation.
      final infoTrigger = find.byKey(
        const ValueKey('billing-upgrade-benefit-joint-info'),
      );
      await tester.ensureVisible(infoTrigger);
      await tester.tap(infoTrigger);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('billing-upgrade-benefit-popover')),
        findsOneWidget,
      );
      expect(
        find.text('Channels you share with people outside your server'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
