import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import 'content_links.dart';

abstract final class WebBillingGate {
  static const history = 'history_30d';
  static const uploadMonthlyQuota = 'upload_monthly_quota';
  static const uploadFileSize = 'upload_file_size';
  static const jointChannelFreeCap = 'joint_channel_free_cap';
  static const jointChannelHostLimit = 'joint_channel_host_limit';
  static const jointChannelOverLimit = 'joint_channel_over_limit';
  static const jointChannelReadOnly = 'joint_channel_read_only';
  static const agentMigration = 'agent_migration';
  static const planDowngraded = 'plan_downgraded';
  static const proTheme = 'pro_theme';
  static const externalChannelFreeLimit = 'external_channel_free_limit';
  static const externalChannelFrozen = 'external_channel_frozen';
  static const general = 'general';

  static const all = {
    history,
    uploadMonthlyQuota,
    uploadFileSize,
    jointChannelFreeCap,
    jointChannelHostLimit,
    jointChannelOverLimit,
    jointChannelReadOnly,
    agentMigration,
    planDowngraded,
    proTheme,
    externalChannelFreeLimit,
    externalChannelFrozen,
    general,
  };
}

Uri webBillingUri({
  required String coordinator,
  required String? slug,
  String? gate,
}) {
  final origin = ContentLinks.originFor(coordinator);
  final path = slug == null || slug.isEmpty ? '/' : '/s/$slug/settings/billing';
  return origin.replace(
    path: path,
    queryParameters: gate != null && WebBillingGate.all.contains(gate)
        ? {'upgrade': gate, 'upgradeCanceled': '1'}
        : null,
    fragment: null,
  );
}

@visibleForTesting
Future<bool> Function(Uri uri) webBillingLauncher = _launch;

Future<bool> _launch(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

Future<bool> openWebBilling({
  required String coordinator,
  required String? slug,
  String? gate,
}) async {
  try {
    return await webBillingLauncher(
      webBillingUri(coordinator: coordinator, slug: slug, gate: gate),
    );
  } on Object {
    return false;
  }
}

Future<bool> openInBrowser(Uri uri) async {
  try {
    return await webBillingLauncher(uri);
  } on Object {
    return false;
  }
}
