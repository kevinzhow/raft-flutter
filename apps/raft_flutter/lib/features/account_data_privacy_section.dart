// Settings › Account › Data & privacy (Web v1.45.0 features/settings/account/
// DataExportSection.tsx): "Share usage data" and Export my data in one
// section. Export my data shows only while data export is on for this person
// (its list route answers 404 while the flag is off, so the app never
// disagrees with the server); otherwise the section is the usage data switch
// alone, as before.
import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import '../platform/attachment_files.dart';
import 'data_export_request_dialog.dart';
import 'data_export_section.dart';
import 'usage_data_card.dart';

class AccountDataPrivacySection extends StatelessWidget {
  const AccountDataPrivacySection({
    super.key,
    required this.controller,
    this.files,
    this.now,
  });

  final WorkspaceController controller;

  /// The tests' save picker.
  final AttachmentFiles? files;

  /// The tests' clock (the wait's end is read against it).
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) => DataExportLoad(
    controller: controller,
    mount: const DataExportMount.personal(),
    builder: (context, view) => view == null
        ? UsageDataSettingsCard(controller: controller)
        : UsageDataSettingsCard(
            controller: controller,
            label: raftText(context, 'Data & privacy'),
            extra: DataExportCard(
              key: const ValueKey('data-export-section'),
              controller: controller,
              mount: const DataExportMount.personal(),
              view: view,
              title: raftText(context, 'Export my data'),
              description: raftText(
                context,
                "Your account and the messages you sent. We'll email you when it's ready, and you can download it for 7 days.",
              ),
              cooldownNotice: raftText(
                context,
                'You can export your data once every 7 days. You can ask again on {date}.',
              ),
              scope: PersonalDataExportScopeStep(
                servers: [
                  for (final server in controller.servers)
                    (id: server.id, name: server.string('name')),
                ],
                contextServerIds: view.list.contextServerIds,
              ),
              files: files,
              now: now,
            ),
          ),
  );
}
