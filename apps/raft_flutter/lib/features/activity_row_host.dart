import 'package:flutter/widgets.dart';

import '../data/workspace_controller.dart';

class ActivityRowHost {
  const ActivityRowHost({
    required this.controller,
    required this.filter,
    required this.interval,
    required this.selected,
    required this.canonical,
    required this.open,
    required this.activate,
    required this.menu,
    required this.action,
    required this.stableSender,
    required this.directorySenderLabel,
    required this.agents,
    required this.people,
    this.located = false,
    this.phoneTouch,
    this.taskV2,
    this.onOpenObject,
    this.onLongPress,
    this.onSecondaryTap,
    this.savedView = false,
    this.listLayout = true,
    this.relativeTime,
    this.pinnedHeight,
    this.separator = false,
    this.topRule = false,
  });
  final WorkspaceController controller;

  final String filter;

  final Duration interval;

  final bool selected;

  final bool located;

  final bool canonical;

  final bool? phoneTouch;

  final bool? taskV2;

  final VoidCallback open;

  final ValueChanged<Map<String, dynamic>>? onOpenObject;
  final void Function(int detail, double? height, {bool pointer}) activate;

  final ValueChanged<Offset> menu;

  final ValueChanged<Offset>? onLongPress, onSecondaryTap;

  final void Function(String action) action;
  final String Function(String key, String Function() build) stableSender;
  final String Function(dynamic id, dynamic type) directorySenderLabel;
  final List<Map<String, dynamic>> agents, people;

  final String Function(dynamic value)? relativeTime;
  final double? pinnedHeight;
  final bool savedView, listLayout, separator, topRule;

  Map<String, dynamic>? agentFor(String id) =>
      agents.where((a) => a['id'] == id).firstOrNull;
}

double? cardHeight(BuildContext context) =>
    (context.findRenderObject() as RenderBox?)?.size.height;
