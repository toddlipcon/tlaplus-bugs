# 17: `resolve_specification` passes un-inlined AST to `collect_temporal`, dropping fairness in parameterized ops

- **Category:** Wrong Evaluation / Liveness False Positive (unique to `tla-rs`)

## Summary

When `Spec` invokes a parameterized helper `MyWF(Step) == WF_x(Step)`, `resolve_specification` inlines `Spec` into `inlined`, uses `inlined` for `box_action_conjuncts`/`collect_init`/`collect_assumptions`, but passes the *un-inlined* `&expr_clone` to `collect_temporal`. As a result, `WF_x(Step)` is silently dropped and `tla-rs` reports a bogus liveness counterexample stuttering at `x = 0`.

## Reproduction

```bash
tla FairParamDropMin.tla --config FairParamDropMin.cfg --check-liveness
```

## Expected vs Actual

- **Expected (TLC):** `MyWF(Step)` expands to `WF_x(Step)`, preventing infinite stuttering at `x = 0`, so `Prop == <>(x = 1)` holds (`exit 0`).
- **Actual (`tla-rs`):** Exits **`1`** (`Liveness property violated: Prop`, `Cycle (1 states): x = 0`).

## Root Cause

In `src/config.rs`:1350-1373 (`resolve_specification`), lines 1350-1351 compute `inlined = inline_temporal_definitions(&expr_clone, ...)` and pass `&inlined` at lines 1353, 1362, 1373, yet line 1367 passes the un-inlined `&expr_clone` to `crate::ast::collect_temporal(...)`.
