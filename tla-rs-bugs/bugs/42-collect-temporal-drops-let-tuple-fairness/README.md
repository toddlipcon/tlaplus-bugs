# 42: `collect_temporal` and `resolve_specification` drop `LET`-wrapped and tuple-quantified fairness in `SPECIFICATION`

- **Category:** False Positive Liveness Violations via Dropped Fairness (unique to `tla-rs`, distinct from `17`)

## Summary

`collect_temporal` and `expr_contains_temporal` lack an `Expr::Let` match arm and silently ignore `LET`-wrapped temporal subformulas. This drops both explicit `(LET k == 1 IN WF_x(Step(k)))` fairness constraints and tuple-quantified `\A <<a, b>> \in {<<0, 1>>} : WF_x(Step(a, b))` (whose desugared AST wraps the body in `Expr::Let`), causing `tla-rs` to explore unfair stuttering cycles and report bogus liveness violations (`exit 1`).

## Reproduction

```bash
tla SpecLetWF.tla --config SpecLetWF.cfg --check-liveness
tla QuantTupleWF.tla --config QuantTupleWF.cfg --check-liveness
```

## Expected vs Actual

- **Expected (TLC):** Fairness requires `Step` to advance `x` from `0` to `1`, so `<>(x = 1)` holds on both specs (`exit 0`).
- **Actual (`tla-rs`):** Both runs drop `WF_x(...)`, emit a self-loop stuttering trace at `x = 0`, and exit **`1`** (`Liveness property violated: Prop`).

## Root Cause

In `src/ast.rs`:583-597 (`expr_contains_temporal`) and `605-680` (`collect_temporal`), there is no `Expr::Let` arm (falling through to `_ => {}` / `false`). Meanwhile, `src/config.rs`:1293-1373 (`resolve_specification`, `collect_assumptions`) assumes `collect_temporal` extracted all fairness and strips quantified fairness via `without_fairness`, and `src/checker.rs`:2612-2623 (`expand_fairness`) likewise calls `collect_temporal` on the `Expr::Let` body produced by tuple destructuring.
