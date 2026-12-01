import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

double messagePreferenceDisplaySize(BuildContext context, double legacySize) =>
    RaftMessageSizeTier.of(legacySize).bodySizeFor(RaftTokens.of(context));
