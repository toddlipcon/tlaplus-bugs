# 11: `collect_temporal` turns disjunctive fairness (`WF \/ WF`) into conjunctive fairness (`exit 0` false negative)

- **Category:** Soundness Bug (Liveness False Negative across both `tableau` and `legacy` engines; unique to `tla-rs`)

## Summary

In `Spec == Init /\ [][Next]_x /\ (WF_x(B) \/ WF_x(A))`, stuttering forever at `x = 0` disables `B`, so `WF_x(B)` holds vacuously and the disjunction `WF_x(B) \/ WF_x(A)` is satisfied while `Prop == <>(x = 1)` is violated. `tla-rs` handles `Expr::Or` identically to `Expr::And` in `collect_temporal`, extracting both `WF_x(B)` and `WF_x(A)` conjunctively and silently exiting `0`.

## Reproduction

```bash
tla DisjFairMin.tla --config DisjFairMin.cfg --check-liveness --liveness-engine tableau
tla DisjFairMin.tla --config DisjFairMin.cfg --check-liveness --liveness-engine legacy
```

## Expected vs Actual

- **Expected (TLC):** Exits **`13`** (`Temporal property Prop was violated.`, counterexample stuttering at `x = 0`).
- **Actual (`tla-rs`):** Both `tableau` and `legacy` liveness engines exit **`0`** (`Model checking complete. No errors found.`).

## Root Cause

In `src/ast.rs`:605-680 (`collect_temporal`, lines 631-634), `Expr::And(l, r) | Expr::Or(l, r)` are handled identically, pushing fairness constraints from both branches of `\/` into `spec.fairness` / `spec.quantified_fairness` (`src/config.rs`:1366), which are enforced conjunctively.
