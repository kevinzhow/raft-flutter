---
name: raft-invariants
description: Formal model checking and deterministic property-based invariant verification for raft-flutter sync, read-state, HTTP/socket client session, cache/storage, navigation, theme, and UI contracts. Use whenever modifying raft_sync, raft_client session/auth/socket, apps/raft_flutter/lib/data or platform storage/cache/nav, or before landing refactors touching stateful client logic.
---

# Raft Flutter Formal Invariant Verification

This skill checks stateful behavior in `raft-flutter` at two levels.

1. **Bounded model checking.** The Python script uses breadth-first search over the transitions it models for `ReadStateLedger` and the contiguous `SyncCore` domain. A failure prints the shortest counterexample found in that model.
2. **Dart regression and property tests.** Seven suites exercise production classes directly in 37 targeted regression cases and 40 deterministic P1–P10 property tests.

## Model maintenance

When a covered transition changes, compare the model in `check_sync_models.py` with `read_state.dart` and `core.dart`. Run the model, its mutation checks, and the corresponding Dart tests.

## Covered Files & Promises

| Area | Verified Source Files | Property / Harm Prevented |
| --- | --- | --- |
| Read-state fencing | `packages/raft_sync/lib/src/read_state.dart` | A stale in-flight snapshot started before `revoke()` or `reset()` can never resurrect a revoked read-state scope. |
| Contiguous sync ordering | `packages/raft_sync/lib/src/core.dart` | `ingestDifference` never silently skips missing contiguous sequence numbers and never emits an inverted gap-repair range (`from > to`). |
| Client session & wire invariants | `packages/raft_client/lib/src/client.dart`, `packages/raft_client/lib/src/models.dart` | Session auth/socket reconnect, cursor/pagination, and error/retry transitions never leak stale session state or violate wire-model contracts. |
| Data, cache & navigation invariants | `apps/raft_flutter/lib/data/{workspace_controller,conversation_read_repository,attachment_disk_cache,source_activity_unread_store,message_history_pages,raft_navigation_history,read_write_queue,session_scope}.dart`, `apps/raft_flutter/lib/platform/{message_history,history_capacity,workspace_cache}.dart` | Cross-server isolation, eviction/cache key safety, unread monotonicity, navigation history bounds, and write-queue ordering hold across randomized sequences. |
| Theme & UI contract invariants | `packages/raft_theme/lib/`, `packages/raft_ui/lib/src/` | Theme token resolution, recipe bundle axes, contrast/geometry invariants, and key UI state transitions hold across all modes and inputs. |

## Quick Run (One Command)

Run from the repository root:

```bash
python3 .claude/skills/raft-invariants/scripts/check_sync_models.py && \
(cd packages/raft_sync && TZ=UTC ../../tool/flutter test test/sync_invariants_pbt_test.dart) && \
(cd packages/raft_client && TZ=UTC ../../tool/flutter test test/client_invariants_pbt_test.dart test/client_remaining_counterexamples_test.dart) && \
(cd packages/raft_theme && TZ=UTC ../../tool/flutter test test/theme_p8_p10_invariants_pbt_test.dart) && \
(cd packages/raft_ui && TZ=UTC ../../tool/flutter test test/ui_p6_p9_invariants_pbt_test.dart) && \
(cd apps/raft_flutter && TZ=UTC ../../tool/flutter test test/data_and_nav_invariants_pbt_test.dart test/remaining_counterexamples_test.dart)
```

To verify the model checker itself can still catch regressions (mutation self-test):

```bash
python3 .claude/skills/raft-invariants/scripts/check_sync_models.py --test-mutations
```

## Interpreting Results

- **Model checker `[FAIL]`**: Read the printed shortest trace (`step 1 ... step N`). Compare each step against the exact line range in `packages/raft_sync/lib/src/read_state.dart` or `core.dart`:
  - If the Dart code actually permits that transition sequence, it is a **real concurrency/state bug** — reproduce it in `packages/raft_sync/test/sync_invariants_pbt_test.dart` and fix the root cause.
  - If the Dart code rejects one of the transitions because a new guard was added, it is **model drift** — update `check_sync_models.py` to match the code, rerun `--test-mutations`, and advance the sync commit above.
- **Dart PBT or `[FIXED]` guard failure**: The test prints the failing seed / counterexample sequence directly against production Dart code. Never weaken a property to make it pass; fix the product regression or, if a product contract intentionally changed, document the contract change and update the property + sync commit together.

## Scope & Honest Limitations

- `check_sync_models.py` exhaustively checks `ReadStateLedger` up to `generation <= 4` and `SyncCore` up to `seq <= 5` with 1 concurrent in-flight snapshot and 2 epochs (`e1`, `e2`). It does not model network transport framing, SQLite disk corruption, or multi-isolate memory races outside the Dart event loop.
- The Dart suites cover the specified seeds and cases. Other inputs and interleavings require separate evidence.
