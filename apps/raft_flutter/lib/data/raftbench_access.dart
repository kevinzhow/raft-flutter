import 'package:raft_client/raft_client.dart';

bool canUseRaftBench(String? role) => role == 'owner' || role == 'admin';

bool isRaftBenchChannel(RaftChannel channel) =>
    !channel.archived &&
    (channel.type == 'channel' ||
        channel.type == 'joint' ||
        (channel.type == 'private' && channel.json['joined'] == true));

const raftbenchFlagKey = 'raftbench_overview_v0';
