# 37: `WF_v(<<A>>_v)` and `SF_v(<<A>>_v)` crash liveness checking

- **Category:** Wrong Rejection / Liveness Evaluation Error on Valid Fairness (unique to `tla-rs`)

## Summary

In TLA+, `WF_v(<<A>>_v)` and `SF_v(<<A>>_v)` are valid fairness constraints equivalent to `WF_v(A)` and `SF_v(A)`. `FairnessTable::build` passes the fairness action directly to `eval` without unwrapping `Expr::DiamondAction`, hitting `temporal operator <<A>>_v (diamond action) reached eval`.

## Reproduction

```bash
tla WFAngleMin.tla --config WFAngleMin.cfg --check-liveness
tla SFAngleMin.tla --config SFAngleMin.cfg --check-liveness
```

## Expected vs Actual

- **Expected (TLC):** Both pass (`exit 0`, `Model checking completed. No error has been found.`, `2 distinct states`).
- **Actual (`tla-rs`):** Both exit **`1`** (`error: temporal operator <<A>>_v (diamond action) reached eval ... note: error occurred while checking the fairness constraints for liveness`).

## Root Cause

`FairnessTable::build` (`src/liveness.rs`:164-242, lines 202, 231) passes the fairness `action` AST directly to `bindings.holds(action, "fairness action")` -> `eval` without unwrapping `Expr::DiamondAction(a, sub)`, hitting the `Expr::DiamondAction` error arm at `src/eval/core.rs`:1734-1736.

## Upstream Fix & Rollout Status

- **Released `v0.24.12` (crates.io `tla-checker` / GitHub Releases, `4bc7c52f`, 2026-12-09):** **Not rolled out** (2/2 cases still reproduce).
- **Upstream `main` (`c58cb4fb`, `0.24.13`, UNRELEASED):** **FIXED** by commit `74717cf` (*"accept angle actions as actions (#452)"*, merged 2026-12-11, fixes `#188`). Verified empirically: both `WFAngleMin` and `SFAngleMin` pass. **Not yet published in any release.**
- **Local fuzzing fork (`b070151`):** Still reproduces (2/2).
