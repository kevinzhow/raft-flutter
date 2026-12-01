import 'dart:async';

import 'package:flutter/widgets.dart';

import '../data/workspace_controller.dart';

VoidCallback? pushedServerPageBack(
  BuildContext context,
  WorkspaceController controller,
) => controller.navigation.mobileRootTab == null
    ? () => unawaited(Navigator.maybeOf(context)?.maybePop())
    : null;

const pushedServerPageBackKey = Key('server-page-mobile-back');
