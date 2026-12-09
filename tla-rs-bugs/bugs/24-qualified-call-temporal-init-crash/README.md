# 24: `QualifiedCall` (`I!Prop`, `I!Fair`) ignored by temporal extraction/classification (`Init` crash)

- **Category:** Wrong Rejection / Liveness & Module Instantiation Error (unique to `tla-rs`)

## Summary

Temporal extraction and classification ignore `Expr::QualifiedCall`. Consequently, referencing an instantiated liveness property (`Prop == I!Live`) or instantiated fairness (`Spec == ... /\ I!Fair`) fails to extract the temporal formula and evaluates `<>` / `WF_vars` as an `Init` state predicate, crashing with `exit 1`.

## Reproduction

```bash
tla QualPropOnly.tla --config QualPropOnly.cfg --check-liveness
tla QualFairOnly.tla --config QualFairOnly.cfg --check-liveness
```

## Expected vs Actual

- **Expected (TLC):** Both pass (`exit 0`, `Model checking completed. No error has been found.`).
- **Actual (`tla-rs`):** Both exit **`1`**:
  - `QualPropOnly.tla`: `error: temporal operator <> (eventually) reached eval ... note: error occurred while evaluating Init`
  - `QualFairOnly.tla`: `error: temporal operator WF_vars (weak fairness) reached eval ... note: error occurred while evaluating Init`

## Root Cause

In `src/ast.rs`: `collect_temporal` (lines 605-680), `has_temporal_operator` (lines 705-729, used by `is_state_level` / `classify_into` at line 1161), and `Normalizer::normalize` (lines 942-949, handling `Expr::Var` and `Expr::FnCall` only) omit `Expr::QualifiedCall`.
