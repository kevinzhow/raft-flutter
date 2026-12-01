import 'package:flutter/foundation.dart';

import 'raftbench_metrics.dart';
import 'raftbench_models.dart';
import 'raftbench_rules.dart';

typedef RaftbenchOpenEvidence = Future<bool> Function(
  String channelId,
  String target,
  String messageId,
);

const raftbenchWorkspaceScope = 'workspace';

const raftbenchOverviewChannelLimit = 20;

const raftbenchHistoryDays = [7, 30, 90];

class RaftbenchOption {
  const RaftbenchOption(
    this.value,
    this.label, {
    this.activityAt,
    this.unjoinedPublic = false,
  });
  final String value, label;
  final String? activityAt;
  final bool unjoinedPublic;
}

enum RaftbenchLoadKind { idle, loading, error, unavailable, ready }

class RaftbenchLoad<T> {
  const RaftbenchLoad(this.kind, [this.value]);
  const RaftbenchLoad.ready(T this.value) : kind = RaftbenchLoadKind.ready;
  final RaftbenchLoadKind kind;
  final T? value;
  bool get loading => kind == RaftbenchLoadKind.loading;
}

class RaftbenchCueReview {
  const RaftbenchCueReview(this.status, this.note);
  final RaftbenchReview status;
  final String note;
  static const unreviewed = RaftbenchCueReview(RaftbenchReview.needsReview, '');
  RaftbenchCueReview copyWith({RaftbenchReview? status, String? note}) =>
      RaftbenchCueReview(status ?? this.status, note ?? this.note);
}

class RaftbenchChannelSummary {
  const RaftbenchChannelSummary(this.channelId, this.messages);
  final String channelId;
  final int messages;
}

class RaftbenchOverviewSnapshot {
  const RaftbenchOverviewSnapshot({
    required this.messages,
    required this.fetchedAt,
    required this.historyLimited,
    required this.mayHaveOlder,
    required this.channels,
    required this.unavailableChannelIds,
    required this.requestedChannels,
  });
  final List<RaftbenchEvidenceMessage> messages;
  final DateTime fetchedAt;
  final bool historyLimited, mayHaveOlder;
  final List<RaftbenchChannelSummary> channels;
  final List<String> unavailableChannelIds;
  final int requestedChannels;
}

abstract interface class RaftbenchOverviewPanel implements Listenable {
  RaftbenchLoad<RaftbenchTaskPeriods> get tasks;
  RaftbenchLoad<RaftbenchTaskSnapshot> get snapshot;
  RaftbenchLoad<RaftbenchCostComparison> get costs;

  RaftbenchWindow? get window;
  bool get anyLoading;
  Future<void> load();
}

abstract interface class RaftbenchHostedPanel implements Listenable {
  RaftbenchDashboard? get data;
  bool get loading;
  bool get saving;

  String? get loadError;
  String? get saveError;
  int get page;

  String get period;

  String? get kind;

  Map<String, RaftbenchGroup>? get groups;
  bool get groupsUnavailable;

  String? get feedbackSaving;
  bool get feedbackError;
  RaftbenchReaderPanel get readers;
  List<RaftbenchServiceAgent> get serviceAgents;
  List<RaftbenchOption> get options;
  String? get modelAgentId;
  String? get modelLabel;
  List<String> get selected;
  String get dateValue;
  bool get invalidHistory;
  bool get changed;
  bool get emptyRange;
  bool get emptyScan;
  bool get noMaterial;
  bool get busy;
  bool get assignmentBlocked;
  String? get availableHistory;
  RaftbenchRun? get run;

  DateTime Function() get now;
  void toggleChannel(String id);
  void setHistoryDate(String value);
  void chooseHistoryDays(int days);
  void setPage(int value);
  void choosePeriod(String value);
  void filterKind(String? value);
  void expandGroup(String kind);
  Future<void> reviewFinding(RaftbenchFeedback feedback, String vote);
  Future<void> toggleAnalysis();
  Future<void> applySettings();
  Future<void> analyzeAvailableHistory();
  Future<void> createServiceAgent();
  Future<void> assignAgent(String agentId);
}

abstract interface class RaftbenchReaderPanel implements Listenable {
  List<RaftbenchReader> get readers;
  bool get failed;
  bool get busy;
  Future<void> toggle(RaftbenchReader reader);
}

abstract interface class RaftbenchRulesPanel implements Listenable {
  String get channelId;
  List<RaftbenchOption> get options;
  int get minimum;
  RaftbenchSignal? get filter;
  String get drillChannelId;
  Map<String, RaftbenchCueReview> get reviews;
  bool get loading;
  bool get failed;
  bool get canScan;
  RaftbenchOverviewSnapshot? get snapshot;
  RaftbenchEvaluation get evaluation;
  List<RaftbenchFinding> get findings;
  RaftbenchFinding? get finding;
  RaftbenchCueReview? get review;
  int get pendingCount;
  Set<String> get evidenceIds;
  List<RaftbenchEvidenceMessage> get evidence;
  Future<void> analyze();
  void setFilter(RaftbenchSignal? kind);
  void changeMinimum(String text);
  void drillTo(String channel);
  void clearDrill();
  void chooseFinding(String id);
  void setNote(String note);
  void confirm();
  void dismiss();
  void reopen();
}
