import 'package:raft_client/raft_client.dart';

import 'system_notification_projection.dart';

const secondFactorRecoveryNoticeId = 'second-factor-recovery';

SecondFactorRecovery? parseSecondFactorRecoveryRead(Object? data) =>
    SecondFactorRecovery.parse(data is Map ? data['recovery'] : null);

SystemNotice? secondFactorRecoveryNotice(SecondFactorRecovery? recovery) =>
    recovery == null
    ? null
    : SystemNotice(
        id: secondFactorRecoveryNoticeId,
        kind: SystemNoticeKind.warning,
        title: recovery.ready ? 'Reset ready' : 'Reset requested',
        body: '',
        destination: SystemNoticeDestination.secondFactorRecovery,
        parameters: {
          'ready': recovery.ready,
          'eligibleAt': recovery.eligibleAt.toIso8601String(),
          'expiresAt': recovery.expiresAt.toIso8601String(),
          'setPasswordFirst': recovery.setPasswordFirst,
        },
      );
