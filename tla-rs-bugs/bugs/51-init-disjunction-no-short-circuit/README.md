# 51: `Init` fails to short-circuit `TRUE \/ <error>` after all state variables are bound

- **Category:** Wrong Rejection / Evaluation Error in `Init` (unique to `tla-rs`)
- **Discovered by:** FuzzTLA metamorphic fuzzing campaign

## Summary

In `Init == x = 0 /\ (TRUE \/ [a \in {1} |-> TRUE][2])`, `x` is already bound by `x = 0`, and the second conjunct is a pure boolean guard whose left disjunct is `TRUE`. TLC evaluates `TRUE \/ ...` with short-circuiting and passes (`exit 0`, 1 distinct state). `tla-rs` (`v0.24.11` and released `v0.24.12`) instead walks both disjuncts of `\/` during `Init` state enumeration and crashes evaluating `[a \in {1} |-> TRUE][2]` (`error: key 2 not in function domain`, `exit 1`).

## Reproduction

```bash
tla Bug9InitOrShortCircuit.tla --config Bug9InitOrShortCircuit.cfg
```

## Expected vs Actual

- **Expected (TLC):** Short-circuits `TRUE \/ ...` once `x = 0` is bound and passes (`exit 0`, 1 distinct state).
- **Actual (`tla-rs` `v0.24.11`, released `v0.24.12`, and local fuzzing fork `b070151`):** Exits **`1`** with `error: key 2 not in function domain`.

## Root Cause

In `src/eval/walk.rs` (`walk_inner`, around lines 345-530): even after every state variable has been assigned in the current state, `walk_inner` continues branching across `Expr::Or` disjuncts to enumerate bindings instead of evaluating the remaining predicate via short-circuiting boolean `eval`.

## Upstream Fix & Rollout Status

- **Released `v0.24.12` (crates.io `tla-checker` / GitHub Releases, `4bc7c52f`, 2026-12-09):** **Not rolled out** (still reproduces).
- **Upstream `main` (`c58cb4fb`, `0.24.13`, UNRELEASED):** **FIXED** by commit `0831f41` (*"evaluate the rest of an action as a boolean once every variable is assigned (#339)"*, merged 2026-12-11, fixes `#345`). Verified empirically: `Bug9InitOrShortCircuit` now passes (`exit 0`, 1 distinct state). **Not yet published in any release.**
- **Local fuzzing fork (`b070151`):** Still open locally (fork branched from `v0.24.11` before `0831f41`).
