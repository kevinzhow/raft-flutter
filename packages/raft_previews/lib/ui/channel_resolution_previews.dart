import 'package:flutter/material.dart';

import '../previews.dart';

import 'package:raft_ui/raft_ui.dart';

@RaftPreviews('Unresolved real channel')
Widget channelResolutionPreview() =>
    const RaftChannelResolutionBody(label: 'Loading channel');
