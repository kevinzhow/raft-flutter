import 'package:raft_ui/raft_ui.dart';

import 'computer_detail_view.dart';

RaftComputerUpgradeOutcome computerUpgradeRequestOutcome(Map machine) {
  final request = machine['upgradeRequest'];
  if (request is! Map) return RaftComputerUpgradeOutcome.none;
  final state = request['state'];
  if (state != 'failed' && state != 'no_response') {
    return RaftComputerUpgradeOutcome.none;
  }
  final current = machine['computerVersion'];
  final target = request['targetVersion'];
  if (current is! String ||
      target is! String ||
      !isComputerSemver(current) ||
      !isComputerSemver(target) ||
      compareComputerVersions(current, target) >= 0) {
    return RaftComputerUpgradeOutcome.none;
  }
  if (state == 'failed') return RaftComputerUpgradeOutcome.failed;
  return compareComputerVersions(current.split('-').first, '1.0.54') < 0
      ? RaftComputerUpgradeOutcome.noResponseOldComputer
      : RaftComputerUpgradeOutcome.noResponse;
}
