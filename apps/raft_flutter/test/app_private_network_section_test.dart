import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/app_private_network_access_controller.dart';
import 'package:raft_flutter/data/user_error.dart' show raftAppErrorFormatter;
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/app_private_network_section.dart';
import 'package:raft_flutter/features/connected_app_editor.dart';
import 'package:raft_flutter/features/second_factor_step_up.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/integ_fixture.dart';

const _path = '/integrations/clients/app-1/private-network-access';
const _origin = 'https://taskboard.tail1234.ts.net';
const _moved = 'https://board.tail1234.ts.net';

Map<String, Object?> _grant({
  String origin = _origin,
  List<String> ranges = const ['100.64.0.0/10'],
  bool inForce = true,
  String updatedAt = '2026-12-01T10:00:00.000Z',
  Map<String, Object?>? updatedBy = const {'id': 'u-1', 'name': 'Ada'},
}) => {
  'origin': origin,
  'addressRanges': ranges,
  'inForce': inForce,
  'updatedAt': updatedAt,
  'updatedBy': updatedBy,
};

Map<String, Object?> _access({
  String appName = 'Taskboard',
  String? ineligibleReason,
  String? manifestOrigin = _origin,
  Map<String, Object?>? grant,
}) => {
  'app': {
    'id': 'app-1',
    'clientKey': 'taskboard',
    'name': appName,
    'appType': 'server_local',
  },
  'ineligibleReason': ineligibleReason,
  'manifestUrl': manifestOrigin == null
      ? null
      : '$manifestOrigin/.well-known/raft-agent-manifest.json',
  'manifestOrigin': manifestOrigin,
  'grant': grant,
};

Map<String, dynamic> _appRecord({
  String publishStatus = 'private',
  String? manifestUrl = '$_origin/.well-known/raft-agent-manifest.json',
}) => {
  'id': 'app-1',
  'clientId': 'taskboard',
  'name': 'Taskboard',
  'description': 'Private board',
  'whenToUse': 'Track tasks',
  'homepageUrl': _origin,
  'returnUrl': '$_origin/cb',
  'agentManifestUrl': manifestUrl,
  'category': 'Developer Tools',
  'allowedScopes': ['openid'],
  'appType': 'server_local',
  'publishStatus': publishStatus,
  'enabled': true,
};

Future<void> _pumpHost(
  WidgetTester t,
  Widget child, {
  Size size = const Size(1280, 1200),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Locale locale = const Locale('en'),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('zh')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: raftTheme(dark: brightness == Brightness.dark),
      builder: (context, page) => RaftErrorScope(
        format: raftAppErrorFormatter,
        child: MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: page!,
        ),
      ),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
  await t.pumpAndSettle();
}

Future<(WorkspaceController, IntegAdapter, AppPrivateNetworkAccessController)>
_mountSection(
  WidgetTester t, {
  required Object? Function() getAnswer,
  Size size = const Size(1280, 1200),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Locale locale = const Locale('en'),
}) async {
  final (w, a) = (await t.runAsync(() => integFixture('owner')))!;
  addTearDown(w.dispose);
  a.routes['GET $_path'] = (_) => getAnswer();
  late AppPrivateNetworkAccessController controller;
  await _pumpHost(
    t,
    Builder(
      builder: (context) {
        controller = AppPrivateNetworkAccessController(
          client: w.client,
          stepUp: (request, {required reason, required accepts}) =>
              withSecondFactorStepUp(
                context,
                w.client,
                request,
                reason: reason,
                accepts: accepts,
              ),
        );
        controller.updateIdentity(
          client: w.client,
          appId: 'app-1',
          server: 's1',
          account: 'alice',
          role: 'owner',
        );
        return _SectionHost(controller: controller);
      },
    ),
    size: size,
    textScale: textScale,
    brightness: brightness,
    locale: locale,
  );
  addTearDown(controller.dispose);
  await t.runAsync(() => controller.load());
  await t.pumpAndSettle();
  return (w, a, controller);
}

class _SectionHost extends StatelessWidget {
  const _SectionHost({required this.controller});
  final AppPrivateNetworkAccessController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final view = controller.view;
      if (view == null) return const SizedBox.shrink();
      return RaftAppEditorSectionCard(
        first: true,
        section: RaftAppEditorSection(
          id: 'private-network',
          title: 'Private network access',
          description: "Lets agents reach this App at a private address, such as one on Tailscale. It works only on self-hosted Computers whose Owner is an owner or admin of this server. Set the Owner on the Computer's page.",
          status: appPrivateNetworkStatusLabel(context, view.state),
          child: AppPrivateNetworkSection(controller: controller),
        ),
      );
    },
  );
}

void main() {
  group('AppPrivateNetworkSection states', () {
    testWidgets('ineligible and noManifest show one line why and no actions', (
      t,
    ) async {
      await _mountSection(
        t,
        getAnswer: () => _access(ineligibleReason: 'disabled'),
      );
      expect(
        find.byKey(const ValueKey('private-network-ineligible')),
        findsOne,
      );
      expect(find.text('Off'), findsOne);
      expect(
        find.text(
          'This App is turned off. Turn it on to allow a private address.',
        ),
        findsOne,
      );
      expect(find.byType(RaftSettingsRecipeButton), findsNothing);

      await _mountSection(
        t,
        getAnswer: () => _access(ineligibleReason: 'not_server_private'),
      );
      expect(
        find.text(
          'Only an App used only on this server can have private network access. This one is shared or published.',
        ),
        findsOne,
      );
      expect(find.byType(RaftSettingsRecipeButton), findsNothing);

      await _mountSection(t, getAnswer: () => _access(manifestOrigin: null));
      expect(
        find.byKey(const ValueKey('private-network-noManifest')),
        findsOne,
      );
      expect(
        find.text(
          'This App has no https agent manifest URL, so there is no address to allow.',
        ),
        findsOne,
      );
      expect(find.byType(RaftSettingsRecipeButton), findsNothing);
    });

    testWidgets(
      'off validates ranges locally and submits exact PUT payload on allow',
      (t) async {
        final puts = <Object?>[];
        final (_, a, _) = await _mountSection(t, getAnswer: _access);
        a.routes['PUT $_path'] = (o) {
          puts.add(o.data);
          return _access(
            grant: _grant(
              ranges: const ['100.64.0.0/10', 'fd7a:115c:a1e0::/48'],
            ),
          );
        };
        expect(find.byKey(const ValueKey('private-network-off')), findsOne);
        expect(find.text(_origin), findsOne);
        await t.tap(find.byKey(const ValueKey('private-network-action-allow')));
        await t.pumpAndSettle();

        expect(
          find.text(
            'One per line, inside private-use space, such as 100.64.0.0/10 for Tailscale. Up to 8.',
          ),
          findsOne,
        );
        expect(
          find.text(
            "Agents on this server's self-hosted Computers will be able to reach $_origin at any address in these ranges, if the Computer's Owner is an owner or admin of this server. Cloud agents won't.",
          ),
          findsOne,
        );

        // Empty -> inline error replaces hint, no HTTP.
        await t.tap(
          find.byKey(const ValueKey('private-network-allow-confirm')),
        );
        await t.pumpAndSettle();
        expect(find.text('Enter at least one address range.'), findsOne);
        expect(
          find.text(
            'One per line, inside private-use space, such as 100.64.0.0/10 for Tailscale. Up to 8.',
          ),
          findsNothing,
        );
        expect(puts, isEmpty);

        // Invalid range shape -> inline error, no HTTP.
        await t.enterText(
          find.byKey(const ValueKey('private-network-ranges-input')),
          'tailnet',
        );
        await t.tap(
          find.byKey(const ValueKey('private-network-allow-confirm')),
        );
        await t.pumpAndSettle();
        expect(
          find.text(
            'tailnet is not an address range. Write it as address/prefix, such as 100.64.0.0/10.',
          ),
          findsOne,
        );
        expect(puts, isEmpty);

        // Too many ranges (>8) -> inline error, no HTTP.
        await t.enterText(
          find.byKey(const ValueKey('private-network-ranges-input')),
          [for (var i = 1; i <= 9; i++) '10.0.$i.0/24'].join('\n'),
        );
        await t.tap(
          find.byKey(const ValueKey('private-network-allow-confirm')),
        );
        await t.pumpAndSettle();
        expect(find.text('Enter at most 8 address ranges.'), findsOne);
        expect(puts, isEmpty);

        // Valid input with blank lines/spaces -> exact PUT body and dialog closes.
        await t.enterText(
          find.byKey(const ValueKey('private-network-ranges-input')),
          '100.64.0.0/10\n\n fd7a:115c:a1e0::/48 \n',
        );
        await t.tap(
          find.byKey(const ValueKey('private-network-allow-confirm')),
        );
        await t.pumpAndSettle();

        expect(puts, [
          {
            'origin': _origin,
            'addressRanges': ['100.64.0.0/10', 'fd7a:115c:a1e0::/48'],
          },
        ]);
        expect(
          find.byKey(const ValueKey('private-network-allow-dialog')),
          findsNothing,
        );
        expect(find.byKey(const ValueKey('private-network-allowed')), findsOne);
        expect(find.text('Allowed'), findsOne);
      },
    );

    testWidgets(
      'allowed shows ranges/attribution, Change prefills ranges, Remove deletes without step-up',
      (t) async {
        var deleted = 0;
        final (_, a, _) = await _mountSection(
          t,
          getAnswer: () => _access(grant: _grant()),
        );
        a.routes['DELETE $_path'] = (_) {
          deleted++;
          return _access();
        };
        expect(find.byKey(const ValueKey('private-network-allowed')), findsOne);
        expect(find.text('100.64.0.0/10'), findsOne);
        final byText = t.widget<Text>(
          find.byKey(const ValueKey('private-network-by')),
        );
        expect(byText.data, startsWith('Allowed by Ada on '));

        // Change opens dialog prefilled with current ranges.
        await t.tap(
          find.byKey(const ValueKey('private-network-action-change')),
        );
        await t.pumpAndSettle();
        final input = t.widget<TextField>(
          find.byKey(const ValueKey('private-network-ranges-input')),
        );
        expect(input.controller?.text, '100.64.0.0/10');
        await t.tap(find.text('Cancel'));
        await t.pumpAndSettle();

        // Remove opens confirmation dialog and deletes on confirm.
        await t.tap(
          find.byKey(const ValueKey('private-network-action-remove')),
        );
        await t.pumpAndSettle();
        expect(find.text('Remove private network access?'), findsOne);
        expect(
          find.text(
            "Agents on this server's self-hosted Computers will no longer reach Taskboard at a private address.",
          ),
          findsOne,
        );
        expect(deleted, 0);
        await t.tap(
          find.byKey(const ValueKey('private-network-remove-confirm')),
        );
        await t.pumpAndSettle();
        expect(deleted, 1);
        expect(find.byKey(const ValueKey('private-network-off')), findsOne);
      },
    );

    testWidgets('allowed with null updatedBy renders Allowed on {date}.', (
      t,
    ) async {
      await _mountSection(
        t,
        getAnswer: () => _access(grant: _grant(updatedBy: null)),
      );
      final byText = t.widget<Text>(
        find.byKey(const ValueKey('private-network-by')),
      );
      expect(byText.data, startsWith('Allowed on '));
    });

    testWidgets(
      'notInForce renders stale banner for all 4 reasons and gates Allow new address',
      (t) async {
        // 1) originMoved -> canAllow is true -> shows both Allow new address + Remove.
        await _mountSection(
          t,
          getAnswer: () =>
              _access(manifestOrigin: _moved, grant: _grant(inForce: false)),
        );
        expect(
          find.byKey(const ValueKey('private-network-notInForce')),
          findsOne,
        );
        expect(find.byKey(const ValueKey('private-network-stale')), findsOne);
        expect(
          find.text(
            "This App's manifest moved to $_moved, so agents don't get this access. Allow the new address, or remove this one.",
          ),
          findsOne,
        );
        expect(
          find.byKey(const ValueKey('private-network-action-allow-new')),
          findsOne,
        );
        expect(
          find.byKey(const ValueKey('private-network-action-remove')),
          findsOne,
        );

        // 2) notServerPrivate -> Remove only.
        await _mountSection(
          t,
          getAnswer: () => _access(
            ineligibleReason: 'not_server_private',
            grant: _grant(inForce: false),
          ),
        );
        expect(
          find.text(
            "This App is shared or published now, so agents don't get this access. Remove it if you no longer need it.",
          ),
          findsOne,
        );
        expect(
          find.byKey(const ValueKey('private-network-action-allow-new')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('private-network-action-remove')),
          findsOne,
        );

        // 3) disabled -> Remove only.
        await _mountSection(
          t,
          getAnswer: () => _access(
            ineligibleReason: 'disabled',
            grant: _grant(inForce: false),
          ),
        );
        expect(
          find.text(
            "This App is turned off, so agents don't get this access. Remove it if you no longer need it.",
          ),
          findsOne,
        );
        expect(
          find.byKey(const ValueKey('private-network-action-allow-new')),
          findsNothing,
        );

        // 4) noManifest -> Remove only.
        await _mountSection(
          t,
          getAnswer: () =>
              _access(manifestOrigin: null, grant: _grant(inForce: false)),
        );
        expect(
          find.text(
            "This App has no https agent manifest URL now, so agents don't get this access. Remove it if you no longer need it.",
          ),
          findsOne,
        );
        expect(
          find.byKey(const ValueKey('private-network-action-allow-new')),
          findsNothing,
        );
      },
    );
  });

  group('Allow & Remove dialog error, conflict, and step-up flows', () {
    testWidgets(
      '400 refusal shows inline sentence, preserves draft, and clears on retry',
      (t) async {
        const refusal =
            '8.8.8.0/24 is not inside private-use space; a range must lie within 10.0.0.0/8.';
        var attempt = 0;
        final (_, a, _) = await _mountSection(t, getAnswer: _access);
        a.routes['PUT $_path'] = (_) {
          attempt++;
          if (attempt == 1) {
            return const IntegReply(400, {
              'code': 'PRIVATE_NETWORK_INVALID_RANGE',
              'error': refusal,
            });
          }
          return _access(grant: _grant());
        };
        await t.tap(find.byKey(const ValueKey('private-network-action-allow')));
        await t.pumpAndSettle();
        await t.enterText(
          find.byKey(const ValueKey('private-network-ranges-input')),
          '8.8.8.0/24',
        );
        await t.tap(
          find.byKey(const ValueKey('private-network-allow-confirm')),
        );
        await t.pumpAndSettle();

        expect(find.text(refusal), findsOne);
        expect(
          find.byKey(const ValueKey('private-network-allow-dialog')),
          findsOne,
        );
        expect(
          t
              .widget<TextField>(
                find.byKey(const ValueKey('private-network-ranges-input')),
              )
              .controller
              ?.text,
          '8.8.8.0/24',
        );

        await t.enterText(
          find.byKey(const ValueKey('private-network-ranges-input')),
          '100.64.0.0/10',
        );
        await t.tap(
          find.byKey(const ValueKey('private-network-allow-confirm')),
        );
        await t.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('private-network-allow-dialog')),
          findsNothing,
        );
        expect(find.byKey(const ValueKey('private-network-allowed')), findsOne);
      },
    );

    testWidgets(
      '409 origin moved stays open with warning banner and sends new origin on next confirm',
      (t) async {
        var reads = 0;
        final puts = <Object?>[];
        final (_, a, _) = await _mountSection(
          t,
          getAnswer: () {
            reads++;
            return reads == 1 ? _access() : _access(manifestOrigin: _moved);
          },
        );
        a.routes['PUT $_path'] = (o) {
          puts.add(o.data);
          if (puts.length == 1) {
            return const IntegReply(409, {
              'code': 'PRIVATE_NETWORK_ORIGIN_CHANGED',
              'error': 'Manifest moved.',
            });
          }
          return _access(
            manifestOrigin: _moved,
            grant: _grant(origin: _moved),
          );
        };
        await t.tap(find.byKey(const ValueKey('private-network-action-allow')));
        await t.pumpAndSettle();
        await t.enterText(
          find.byKey(const ValueKey('private-network-ranges-input')),
          '100.64.0.0/10',
        );
        await t.tap(
          find.byKey(const ValueKey('private-network-allow-confirm')),
        );
        await t.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('private-network-changed-meanwhile')),
          findsOne,
        );
        expect(
          t
              .widget<Text>(
                find.byKey(const ValueKey('private-network-dialog-origin')),
              )
              .data,
          _moved,
        );
        expect(
          t
              .widget<Text>(
                find.byKey(const ValueKey('private-network-consequence')),
              )
              .data,
          contains('reach $_moved at'),
        );

        await t.tap(
          find.byKey(const ValueKey('private-network-allow-confirm')),
        );
        await t.pumpAndSettle();
        expect(puts, [
          {
            'origin': _origin,
            'addressRanges': ['100.64.0.0/10'],
          },
          {
            'origin': _moved,
            'addressRanges': ['100.64.0.0/10'],
          },
        ]);
        expect(
          find.byKey(const ValueKey('private-network-allow-dialog')),
          findsNothing,
        );
        expect(find.byKey(const ValueKey('private-network-allowed')), findsOne);
      },
    );

    testWidgets('409 gone closes dialog and hides section', (t) async {
      var reads = 0;
      final (_, a, _) = await _mountSection(
        t,
        getAnswer: () {
          reads++;
          return reads == 1
              ? _access()
              : const IntegReply(404, {'error': 'Not found'});
        },
      );
      a.routes['PUT $_path'] = (_) => const IntegReply(409, {
        'code': 'PRIVATE_NETWORK_ORIGIN_CHANGED',
        'error': 'Gone',
      });
      await t.tap(find.byKey(const ValueKey('private-network-action-allow')));
      await t.pumpAndSettle();
      await t.enterText(
        find.byKey(const ValueKey('private-network-ranges-input')),
        '100.64.0.0/10',
      );
      await t.tap(find.byKey(const ValueKey('private-network-allow-confirm')));
      await t.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('private-network-allow-dialog')),
        findsNothing,
      );
      expect(
        find.byKey(
          const ValueKey('connected-app-editor-section-private-network'),
        ),
        findsNothing,
      );
    });

    testWidgets(
      'two-step verification opens above Allow dialog; cancel keeps draft without error, verify completes allow',
      (t) async {
        var steppedUp = false;
        final (_, a, _) = await _mountSection(t, getAnswer: _access);
        a.routes['PUT $_path'] = (_) {
          if (!steppedUp) {
            return const IntegReply(403, {
              'error': "Verify it's you first.",
              'code': 'second_factor_step_up_required',
              'methods': ['totp'],
            });
          }
          return _access(grant: _grant());
        };
        a.routes['POST /auth/second-factor/step-up'] = (_) {
          steppedUp = true;
          return {'ok': true};
        };

        await t.tap(find.byKey(const ValueKey('private-network-action-allow')));
        await t.pumpAndSettle();
        await t.enterText(
          find.byKey(const ValueKey('private-network-ranges-input')),
          '100.64.0.0/10',
        );
        await t.tap(
          find.byKey(const ValueKey('private-network-allow-confirm')),
        );
        await t.pump();
        await t.pump(const Duration(milliseconds: 50));

        // Step-up dialog opened on top with the private-network reason.
        expect(find.text("Verify it's you"), findsOne);
        expect(find.text(StepUpReason.privateNetwork.description), findsOne);

        // Cancel step-up -> Allow dialog remains open, draft preserved, no error banner.
        await t.tap(find.text('Cancel').last);
        await t.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('private-network-allow-dialog')),
          findsOne,
        );
        expect(find.byType(RaftErrorBanner), findsNothing);
        expect(
          t
              .widget<TextField>(
                find.byKey(const ValueKey('private-network-ranges-input')),
              )
              .controller
              ?.text,
          '100.64.0.0/10',
        );

        // Confirm again and complete step-up -> PUT retries and closes dialog.
        await t.tap(
          find.byKey(const ValueKey('private-network-allow-confirm')),
        );
        await t.pump();
        await t.pump(const Duration(milliseconds: 50));
        await t.enterText(find.byType(TextField).last, '123456');
        await t.pump();
        await t.tap(find.text('Verify'));
        await t.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('private-network-allow-dialog')),
          findsNothing,
        );
        expect(find.byKey(const ValueKey('private-network-allowed')), findsOne);
      },
    );

    testWidgets(
      'unexpected server error on PUT and DELETE surfaces in dialog and preserves view',
      (t) async {
        final (_, a, controller) = await _mountSection(
          t,
          getAnswer: () => _access(grant: _grant()),
        );
        a.routes['PUT $_path'] = (_) =>
            const IntegReply(500, {'error': 'Database busy'});
        a.routes['DELETE $_path'] = (_) =>
            const IntegReply(500, {'error': 'Delete failed'});

        await t.tap(
          find.byKey(const ValueKey('private-network-action-change')),
        );
        await t.pumpAndSettle();
        await t.tap(
          find.byKey(const ValueKey('private-network-allow-confirm')),
        );
        await t.pumpAndSettle();
        expect(find.byType(RaftErrorBanner), findsOne);
        expect(find.text('Database busy'), findsOne);
        expect(controller.view?.grant?.origin, _origin);
        await t.tap(find.text('Cancel'));
        await t.pumpAndSettle();

        await t.tap(
          find.byKey(const ValueKey('private-network-action-remove')),
        );
        await t.pumpAndSettle();
        await t.tap(
          find.byKey(const ValueKey('private-network-remove-confirm')),
        );
        await t.pumpAndSettle();
        expect(find.byType(RaftErrorBanner), findsOne);
        expect(find.text('Delete failed'), findsOne);
        expect(controller.view?.grant?.origin, _origin);
      },
    );
  });

  group('ConnectedAppEditor integration', () {
    Future<(WorkspaceController, IntegAdapter)> openEditor(
      WidgetTester t, {
      required Object? Function() privateNetworkGet,
      Map<String, dynamic>? app,
    }) async {
      final (w, a) = (await t.runAsync(() => integFixture('owner')))!;
      addTearDown(w.dispose);
      a.routes['GET /integrations/clients/app-1/share-links'] = (_) => [];
      a.routes['GET /integrations/clients/app-1/app-notifications'] = (_) => {
        'enabled': false,
        'endpoint_url': null,
        'has_signing_secret': false,
        'requested_groups': <String>[],
        'requested_events': <String>[],
      };
      a.routes['GET /integrations/clients/app-1/action-endpoint'] = (_) => {
        'card_buttons': {
          'mode': 'own_server',
          'state': 'on',
          'action_endpoint': '$_origin/actions',
        },
      };
      a.routes['GET $_path'] = (_) => privateNetworkGet();
      final secret = ValueNotifier<ConnectedAppSecret?>(null);
      addTearDown(secret.dispose);
      await _pumpHost(
        t,
        SizedBox(
          height: 1100,
          child: ConnectedAppEditor(
            controller: w,
            app: app ?? _appRecord(),
            secret: secret,
            onSaved: ({created}) async {},
            onClose: () {},
            onDenied: (_) => false,
          ),
        ),
      );
      return (w, a);
    }

    testWidgets(
      'mounts private-network before card-buttons, reloads on share change, and hides on workspace end',
      (t) async {
        var reads = 0;
        var shared = false;
        final (w, a) = await openEditor(
          t,
          privateNetworkGet: () {
            reads++;
            return shared
                ? _access(ineligibleReason: 'not_server_private')
                : _access();
          },
        );
        expect(reads, 1);
        final privFinder = find.byKey(
          const ValueKey('connected-app-editor-section-private-network'),
        );
        final cardFinder = find.byKey(
          const ValueKey('connected-app-editor-section-card-buttons'),
        );
        expect(privFinder, findsOne);
        expect(cardFinder, findsOne);
        expect(
          t.getTopLeft(privFinder).dy,
          lessThan(t.getTopLeft(cardFinder).dy),
        );

        // Creating a share link changes appType/publishStatus -> triggers reload.
        a.routes['POST /integrations/clients/app-1/share-links'] = (_) {
          shared = true;
          return {
            'client': {..._appRecord(), 'appType': 'private_shared'},
            'link': {'id': 'l1', 'targetServerSlug': 'partner'},
            'token': 'tok',
          };
        };
        final shareField = find.byKey(
          const ValueKey('connected-app-share-target-input'),
        );
        await t.ensureVisible(shareField);
        await t.enterText(shareField, 'partner');
        await t.pump();
        final createBtn = find.byKey(
          const ValueKey('connected-app-share-create-button'),
        );
        await t.ensureVisible(createBtn);
        await t.tap(createBtn);
        await t.pumpAndSettle();
        expect(reads, 2);
        expect(
          find.byKey(const ValueKey('private-network-ineligible')),
          findsOne,
        );

        // Switching servers ends this workspace -> section hides immediately.
        w.client.selectServer('s2');
        await t.pumpAndSettle();
        expect(privFinder, findsNothing);
      },
    );

    testWidgets('hides section completely when GET fails (404/403)', (t) async {
      await openEditor(
        t,
        privateNetworkGet: () => const IntegReply(404, {'error': 'Not found'}),
      );
      expect(
        find.byKey(
          const ValueKey('connected-app-editor-section-private-network'),
        ),
        findsNothing,
      );
    });

    testWidgets(
      'logout closes open Allow dialog, hides section, and sends zero extra GETs',
      (t) async {
        var reads = 0;
        final (w, _) = await openEditor(
          t,
          privateNetworkGet: () {
            reads++;
            return _access();
          },
        );
        expect(reads, 1);
        final allowBtn = find.byKey(
          const ValueKey('private-network-action-allow'),
        );
        await t.ensureVisible(allowBtn);
        await t.tap(allowBtn);
        await t.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('private-network-allow-dialog')),
          findsOne,
        );

        await t.runAsync(() => w.client.logout());
        await t.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('private-network-allow-dialog')),
          findsNothing,
        );
        expect(
          find.byKey(
            const ValueKey('connected-app-editor-section-private-network'),
          ),
          findsNothing,
        );
        expect(reads, 1);
      },
    );
  });

  group('Localization & responsive themes', () {
    testWidgets('zh-CN renders exact Web privateNetwork labels', (t) async {
      await _mountSection(
        t,
        locale: const Locale('zh'),
        getAnswer: () => _access(grant: _grant()),
      );
      expect(find.text('私有网络访问'), findsOne);
      expect(find.text('已允许'), findsOne);
      expect(find.text('更改'), findsOne);
      expect(find.text('移除'), findsOne);

      await _mountSection(t, locale: const Locale('zh'), getAnswer: _access);
      expect(find.text('未开启'), findsOne);
      expect(find.text('允许私有地址'), findsOne);
      await t.tap(find.byKey(const ValueKey('private-network-action-allow')));
      await t.pumpAndSettle();
      expect(
        find.text('每行一个，须在私有地址空间内，例如 Tailscale 用的 100.64.0.0/10。最多 8 个。'),
        findsOne,
      );
    });

    for (final (brightness, size) in const [
      (Brightness.light, Size(390, 844)),
      (Brightness.dark, Size(390, 844)),
      (Brightness.light, Size(1280, 800)),
      (Brightness.dark, Size(1280, 800)),
    ]) {
      testWidgets(
        'fits $brightness ${size.width.toInt()}x${size.height.toInt()} at 2x text scale',
        (t) async {
          var reads = 0;
          final (_, a, _) = await _mountSection(
            t,
            size: size,
            textScale: 2.0,
            brightness: brightness,
            getAnswer: () {
              reads++;
              return reads == 1
                  ? _access(
                      manifestOrigin: _moved,
                      grant: _grant(
                        inForce: false,
                        ranges: const ['100.64.0.0/10', 'fd7a:115c:a1e0::/48'],
                      ),
                    )
                  : _access(manifestOrigin: 'https://third.tail1234.ts.net');
            },
          );
          a.routes['PUT $_path'] = (_) => const IntegReply(409, {
            'code': 'PRIVATE_NETWORK_ORIGIN_CHANGED',
            'error': 'Moved',
          });
          expect(t.takeException(), isNull);
          final allowNew = find.byKey(
            const ValueKey('private-network-action-allow-new'),
          );
          await t.ensureVisible(allowNew);
          await t.tap(allowNew);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);

          final confirm = find.byKey(
            const ValueKey('private-network-allow-confirm'),
          );
          await t.ensureVisible(confirm);
          await t.tap(confirm);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
          expect(
            find.byKey(const ValueKey('private-network-changed-meanwhile')),
            findsOne,
          );
          await t.ensureVisible(confirm);
          await t.pumpAndSettle();
          expect(confirm.hitTestable(), findsOne);
        },
      );
    }
  });
}
