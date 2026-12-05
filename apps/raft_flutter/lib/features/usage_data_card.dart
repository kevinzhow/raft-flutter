// Settings > Account "Share usage data" card: Web UsageDataSettingsCard
// (packages/web/src/components/settings/UsageDataSettings.tsx), shown to
// everyone (Web 1.24 UsageDataSettings.tsx:57-67; the
// `product_analytics_settings_v0` flag is retired); saves on toggle
// (`PATCH /auth/me {shareUsageData}`), a failure shows the warning banner.
import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/workspace_controller.dart';
import 'management_support.dart';

class UsageDataSettingsCard extends StatefulWidget {
  const UsageDataSettingsCard({
    super.key,
    required this.controller,
    this.label,
    this.extra,
  });
  final WorkspaceController controller;

  /// The section's heading, when something else shares it: Data & privacy,
  /// with Export my data under the switch (Web `UsageDataSettingsCard`
  /// `label`, v1.45 DataExportSection.tsx).
  final String? label;

  /// What shares the section, under the switch.
  final Widget? extra;
  @override
  State<UsageDataSettingsCard> createState() => _UsageDataSettingsCardState();
}

class _UsageDataSettingsCardState extends State<UsageDataSettingsCard> {
  static final privacyUrl = Uri.parse('https://raft.build/privacy');
  WorkspaceController get w => widget.controller;
  bool saving = false, failed = false;

  /// `SHARE_USAGE_DATA_DEFAULT` (@botiverse/raft-shared) is off.
  bool get shared => w.client.user?.json['shareUsageData'] == true;

  Future<void> change(bool checked) async {
    final identity = pageIdentity(w);
    setState(() {
      saving = true;
      failed = false;
    });
    try {
      final data = await w.command(
        'PATCH',
        '/auth/me',
        data: {'shareUsageData': checked},
      );
      if (!mounted || identity != pageIdentity(w)) return;
      if (data is Map) {
        w.client.user = RaftRecord({
          ...?w.client.user?.json,
          ...Map<String, dynamic>.from(data),
        });
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // A section of its own, with the same header as Administration's
    // workspace switch (v1.24 UsageDataSettings.tsx).
    final card = RaftAdminSwitchCard(
      switchKey: const ValueKey('usage-data-switch'),
      title: 'Share usage data',
      description: 'Help improve Raft by sharing which pages and features you use. Never includes your messages or other content.',
      descriptionLink: 'Learn more',
      onDescriptionLink: () =>
          launchUrl(privacyUrl, mode: LaunchMode.externalApplication),
      checked: shared,
      onChanged: saving ? null : change,
      error: failed ? "Couldn't save this setting. Try again." : null,
    );
    return RaftAdminSection(
      regionKey: const ValueKey('usage-data-card'),
      label: widget.label ?? 'Product analytics',
      // The heading's words change with the label; its icon does not (Web
      // UsageDataSettings.tsx keeps `BarChart3` under Data & privacy).
      glyph: RaftGlyph.barChart3,
      child: widget.extra == null
          ? card
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: RaftSpace.x3,
              children: [card, widget.extra!],
            ),
    );
  }
}
