// An agent whose runtime is retired (Web v1.45 shared/src/runtimeCatalog.ts
// RETIRED_RUNTIME_IDS, utils/runtimeRetiredCopy.ts,
// components/agent/useAgentRuntimeRetired.ts): the server refuses every start
// and its messages wait unread, so the status surfaces read the way out
// ("Change runtime") instead of "Offline". Which runtime to switch to differs
// per retired runtime, so each has its own sentence.
import 'agent_runtime_catalog.dart' show runtimeInfos;

/// `RETIRED_RUNTIME_IDS`: every one is also deprecated in the catalog.
const retiredRuntimeIds = <String>{'kimi', 'gemini', 'copilot'};

/// `isRuntimeRetired`.
bool isRuntimeRetired(Object? runtime) =>
    runtime is String && retiredRuntimeIds.contains(runtime);

/// `RETIRED_RUNTIME_REPLACEMENTS`: the runtime each retired one's words
/// suggest switching to; null means any other runtime.
const retiredRuntimeReplacements = <String, String?>{
  'kimi': 'kimi-sdk',
  'gemini': 'antigravity',
  'copilot': null,
};

/// `retiredRuntimeNeedsComputerUpdate`: whether the agent's Computer is too
/// old to offer the retired runtime's suggested replacement, so updating the
/// Computer has to come first. The same rule as the runtime pickers'
/// "(update required)": an in-process replacement (Kimi Code) the Computer
/// does not report means a Computer that predates it, while a command-line
/// replacement it does not report (Antigravity) may just not be installed. No
/// Computer, or one that never reported its runtimes: not decided, so false.
bool retiredRuntimeNeedsComputerUpdate(
  String runtime,
  Iterable<String>? machineRuntimeIds,
) {
  final replacement = retiredRuntimeReplacements[runtime];
  if (replacement == null || machineRuntimeIds == null) return false;
  final info = runtimeInfos.where((r) => r.id == replacement).firstOrNull;
  return info != null &&
      info.supported &&
      info.binary.isEmpty &&
      !machineRuntimeIds.contains(replacement);
}

/// `runtimeRetiredLeadsWithComputerUpdate`: whether the words lead with
/// updating the Computer, which only a runtime that has such words does.
bool runtimeRetiredLeadsWithComputerUpdate(
  String runtime,
  bool computerUpdateFirst,
) => computerUpdateFirst && runtime == 'kimi';

/// `formatRuntimeRetiredText(length: 'full')`: the words where there is room
/// (the profile, the DM's header). `{runtime}` is the runtime's display name.
const runtimeRetiredFullText = '{runtime} is no longer supported';

/// `formatRuntimeRetiredText(length: 'short')`: where there is no room (the
/// member list, the sidebar), the action that gets the agent out.
String runtimeRetiredShortText(String runtime, bool computerUpdateFirst) =>
    runtimeRetiredLeadsWithComputerUpdate(runtime, computerUpdateFirst)
    ? 'Computer update required'
    : 'Change runtime';

/// `formatRuntimeRetiredDetail`: why it can't start, where to switch and what
/// is kept (the chip's hover, the profile's notice, above a DM's composer).
String runtimeRetiredDetail(String runtime, bool computerUpdateFirst) {
  if (runtimeRetiredLeadsWithComputerUpdate(runtime, computerUpdateFirst)) {
    return "The old Kimi CLI is retired, so this agent can't start. This Computer is too old to run Kimi Code: update the Computer first, then switch the runtime in the agent's settings. Its workspace and MEMORY.md are kept; the conversation starts fresh.";
  }
  return switch (runtime) {
    'kimi' =>
      "The old Kimi CLI is retired, so this agent can't start. Switch its runtime to Kimi Code in the agent's settings to keep using it. Its workspace and MEMORY.md are kept; the conversation starts fresh.",
    'gemini' =>
      "Gemini CLI is retired, so this agent can't start. Switch it to Antigravity or another runtime in the agent's settings to keep using it. Its workspace and MEMORY.md are kept; the conversation starts fresh.",
    _ =>
      "GitHub Copilot CLI is retired, so this agent can't start. Switch it to another runtime in the agent's settings to keep using it. Its workspace and MEMORY.md are kept; the conversation starts fresh.",
  };
}
