import 'package:raft_client/raft_client.dart';

const runtimeFormV2MarkerHeaders = {'X-Raft-Runtime-Form-V2': '1'};

T readRuntimeOptions<T>(T Function() read) =>
    RaftClient.runWithHeaders(runtimeFormV2MarkerHeaders, read);
