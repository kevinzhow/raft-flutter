#!/usr/bin/env python3
"""Bounded explicit-state BFS model checker for raft_sync core state machines.

Faithful abstraction of:
  1. ReadStateLedger (packages/raft_sync/lib/src/read_state.dart:65-174)
  2. SyncCore contiguous domain (packages/raft_sync/lib/src/core.dart:243-355)

Exit code 0 when all checked invariants hold within bounds; 1 on any violation.
Run with `--test-mutations` to prove every invariant is falsifiable (each
deliberate mutation must produce a counterexample).
"""
from collections import deque
import sys


def bfs_check(name, init_state, next_fn, invariants, max_states=100000):
    q = deque([init_state])
    parent = {init_state: (None, None)}
    broken = {}
    explored = 0
    while q and explored < max_states:
        s = q.popleft()
        explored += 1
        for inv_name, inv_fn in invariants:
            if inv_name not in broken and not inv_fn(s):
                path = []
                cur = s
                while parent[cur][0] is not None:
                    prev, act = parent[cur]
                    path.append((act, cur))
                    cur = prev
                path.reverse()
                broken[inv_name] = (init_state, path)
        for act, nxt in next_fn(s):
            if nxt not in parent:
                parent[nxt] = (s, act)
                q.append(nxt)
    return explored, (not q), broken


def print_result(name, explored, complete, broken, invariants):
    print(f"\n=== MODEL: {name} (explored {explored} states, complete={complete}) ===")
    for inv_name, _ in invariants:
        if inv_name not in broken:
            status = "PROVED (bounded exhaustive)" if complete else f"NO VIOLATION (within {explored} states)"
            print(f"  [PASS] {inv_name}: {status}")
        else:
            s0, path = broken[inv_name]
            print(f"  [FAIL] {inv_name}: COUNTEREXAMPLE in {len(path)} steps:")
            print(f"         init: {s0}")
            for i, (act, st) in enumerate(path, 1):
                print(f"         step {i}: {act} => {st}")


# ==============================================================================
# MODEL 1: ReadStateLedger (packages/raft_sync/lib/src/read_state.dart:45-174)
# State: (acc_ver, acc_gen, revoked_at, reset_at, gen, revoked_since_req, inflight)
#   inflight: None or (req_gen, kind, snap_ver, auth_absence)
# ==============================================================================
def make_m1_next(drop_revoke_fence=False):
    def m1_next(s):
        acc_ver, acc_gen, revoked_at, reset_at, gen, revoked_live, inflight = s
        if gen >= 4:
            return
        # 1. Start GET /channels/unread capturing generationAtRequest = gen
        if inflight is None:
            for auth in (True, False):
                yield (
                    f"StartSnapshot(gen={gen}, absent, auth={auth})",
                    (acc_ver, acc_gen, revoked_at, reset_at, gen, False, (gen, "absent", 0, auth)),
                )
            for v in (1, 2):
                yield (
                    f"StartSnapshot(gen={gen}, present v={v})",
                    (acc_ver, acc_gen, revoked_at, reset_at, gen, False, (gen, "present", v, True)),
                )
        # 2. consumeUpdate (read_state.dart:45-80)
        for v in (1, 2, 3):
            if acc_ver is not None and v <= acc_ver:
                continue
            ngen = gen + 1
            yield (
                f"consumeUpdate(v={v})",
                (v, ngen, None, reset_at, ngen, False, inflight),
            )
        # 3. revoke() (read_state.dart:157-163)
        if acc_ver is not None or inflight is not None:
            ngen = gen + 1
            yield (
                "revoke()",
                (None, None, ngen, reset_at, ngen, True, inflight),
            )
        # 4. reset() (read_state.dart:165-173)
        if acc_ver is not None or inflight is not None:
            ngen = gen + 1
            yield (
                "reset()",
                (None, None, None, ngen, ngen, True, inflight),
            )
        # 5. Deliver in-flight consumeSnapshot (read_state.dart:82-125)
        if inflight is not None:
            req_gen, kind, sv, auth = inflight
            if drop_revoke_fence:
                superseded = (acc_gen is not None) and (acc_gen > req_gen)
            else:
                fence = reset_at
                if revoked_at is not None and revoked_at > fence:
                    fence = revoked_at
                if acc_gen is not None and acc_gen > fence:
                    fence = acc_gen
                superseded = fence > req_gen

            if kind == "absent":
                if superseded or (acc_ver is not None and not auth):
                    yield (
                        "consumeSnapshot(absent) -> stale",
                        (acc_ver, acc_gen, revoked_at, reset_at, gen, revoked_live, None),
                    )
                else:
                    if acc_ver is not None:
                        ngen = gen + 1
                        yield (
                            "consumeSnapshot(absent) -> cleared",
                            (None, None, ngen, reset_at, ngen, revoked_live, None),
                        )
                    else:
                        yield (
                            "consumeSnapshot(absent) -> cleared(noop)",
                            (None, None, revoked_at, reset_at, gen, revoked_live, None),
                        )
            else:
                if superseded or (acc_ver is not None and sv <= acc_ver):
                    yield (
                        f"consumeSnapshot(present v={sv}) -> stale",
                        (acc_ver, acc_gen, revoked_at, reset_at, gen, revoked_live, None),
                    )
                else:
                    ngen = gen + 1
                    yield (
                        f"consumeSnapshot(present v={sv}) -> ACCEPTED",
                        (sv, ngen, None, reset_at, ngen, revoked_live, None),
                    )
    return m1_next


M1_INIT = (None, None, None, 0, 0, False, None)
M1_INVARIANTS = [
    ("RevokedScopeNeverResurrectedByPreRevokeSnapshot", lambda s: not (s[5] and s[0] is not None)),
    ("AcceptedGenNeverExceedsLedgerGen", lambda s: s[1] is None or s[1] <= s[4]),
]


# ==============================================================================
# MODEL 2: SyncCore Contiguous Domain (packages/raft_sync/lib/src/core.dart:243-355)
# State: (applied, epoch, repair, folded, saw_gap_skip, from_gt_to)
# ==============================================================================
def make_m2_next(allow_gap_skip=False, allow_bad_range=False):
    def m2_next(s):
        applied, epoch, repair, folded, saw_gap_skip, from_gt_to = s
        if len(folded) > 4:
            return
        # 1. ingestSnapshot(watermark, epoch) (core.dart:243-274)
        for ep in ("e1", "e2"):
            for wm in (1, 3):
                same_epoch = (epoch is None) or (ep is None) or (epoch == ep)
                if same_epoch and applied is not None and wm < applied:
                    continue
                if same_epoch and applied is not None and wm == applied and not repair:
                    continue
                yield (
                    f"ingestSnapshot(wm={wm}, ep={ep})",
                    (wm, ep, False, tuple(range(1, wm + 1)), saw_gap_skip, from_gt_to),
                )
        # 2. ingestDifference (core.dart:276-355)
        if applied is not None:
            for evs, to_seq, partial in [
                ((applied + 1,), applied + 1, False),
                ((applied + 2,), applied + 2, False),  # gap in contiguous domain
                ((), max(1, applied - 1), True),       # stale partial diff (toSeq < applied)
            ]:
                if to_seq > 5:
                    continue
                cur_applied = applied
                cur_folded = set(folded)
                gap_hit = False
                gap_skipped = saw_gap_skip
                for seq in sorted(evs):
                    if cur_applied is not None and seq <= cur_applied:
                        continue
                    if not allow_gap_skip and seq != cur_applied + 1:
                        gap_hit = True
                        break
                    if seq > cur_applied + 1:
                        gap_skipped = True
                    cur_folded.add(seq)
                    cur_applied = seq
                if allow_gap_skip and to_seq > cur_applied:
                    gap_skipped = True
                    cur_applied = to_seq
                incomplete = gap_hit or (to_seq > cur_applied)
                if partial or incomplete:
                    next_from = cur_applied + 1
                    next_to = to_seq if allow_bad_range else max(to_seq, next_from)
                    bad_range = from_gt_to or (next_from > next_to)
                    n_repair = True
                else:
                    bad_range = from_gt_to
                    n_repair = False
                yield (
                    f"ingestDifference(evs={evs}, to={to_seq}, partial={partial})",
                    (cur_applied, epoch, n_repair, tuple(sorted(cur_folded)), gap_skipped, bad_range),
                )
    return m2_next


M2_INIT = (None, None, False, (), False, False)
M2_INVARIANTS = [
    ("ContiguousDifferenceNeverSilentlySkipsGap", lambda s: not s[4]),
    ("GapRepairRequestRangeAlwaysValid_FromLeTo", lambda s: not s[5]),
]


def run_all():
    failed = False
    for name, init, next_fn, invs in [
        ("ReadStateLedger (read_state.dart:45-174)", M1_INIT, make_m1_next(), M1_INVARIANTS),
        ("SyncCore Contiguous Domain (core.dart:243-355)", M2_INIT, make_m2_next(), M2_INVARIANTS),
    ]:
        explored, complete, broken = bfs_check(name, init, next_fn, invs)
        print_result(name, explored, complete, broken, invs)
        if broken:
            failed = True
    return not failed


def run_mutations():
    cases = [
        ("Mutation 1: drop _revokedAt/_resetAt fence in ReadStateLedger", M1_INIT, make_m1_next(drop_revoke_fence=True), M1_INVARIANTS, "RevokedScopeNeverResurrectedByPreRevokeSnapshot"),
        ("Mutation 2: allow contiguous gap skip in SyncCore", M2_INIT, make_m2_next(allow_gap_skip=True), M2_INVARIANTS, "ContiguousDifferenceNeverSilentlySkipsGap"),
        ("Mutation 3: drop max(toSeq, nextFrom) clamp in SyncCore", M2_INIT, make_m2_next(allow_bad_range=True), M2_INVARIANTS, "GapRepairRequestRangeAlwaysValid_FromLeTo"),
    ]
    all_caught = True
    for label, init, next_fn, invs, expected_inv in cases:
        explored, complete, broken = bfs_check(label, init, next_fn, invs)
        caught = expected_inv in broken
        print(f"  [{'CAUGHT' if caught else 'MISSED'}] {label} -> expected {expected_inv} (explored {explored})")
        if not caught:
            all_caught = False
    return all_caught


if __name__ == "__main__":
    if "--test-mutations" in sys.argv:
        ok = run_mutations()
        sys.exit(0 if ok else 1)
    ok = run_all()
    sys.exit(0 if ok else 1)
