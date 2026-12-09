# 12: No-cfg `*Spec --check-liveness` silently drops negated/implication temporal conjuncts (`exit 0` false negative)

- **Category:** Soundness Bug (Liveness False Negative in No-Cfg `*Spec` Mode; unique to `tla-rs`)

## Summary

When run without a `.cfg` file, `tla-rs --check-liveness` extracts temporal conjuncts from `*Spec` definitions and checks them as properties. However, `collect_temporal` ignores `Expr::Not`, `Expr::Implies`, `Expr::Equiv`, `Expr::If`, `Expr::Let`, and `Expr::Var`, so negated (`~<>(x = 0)`) or implication (`(x = 0) => <>(x = 1)`) conjuncts are silently discarded without even emitting the deprecation warning, exiting `0` on violated properties.

## Reproduction

```bash
# False negatives (violated temporal conjuncts dropped, exit 0):
tla NoCfgTemporalDropMin.tla --check-liveness
tla ImpSpec.tla --check-liveness

# Positive baseline (direct <> conjunct is extracted and fails with exit 1):
tla PositiveSpec.tla --check-liveness
```

## Expected vs Actual

- **Expected:** On the stuttering `x = 0` behavior, `~<>(x = 0)` and `(x = 0) => <>(x = 1)` are both false (`exit 1`), just like `PositiveSpec.tla` (`<>(x = 1)` -> `exit 1`).
- **Actual (`tla-rs`):** Both `NoCfgTemporalDropMin.tla` and `ImpSpec.tla` emit no warning and silently exit **`0`** (`Model checking complete. No errors found.`).

## Root Cause

`extract_fairness_and_liveness` (`src/parser/spec.rs`:171-175, 459-484) calls `collect_temporal` (`src/ast.rs`:605-680), which—like `expr_contains_temporal` (`src/ast.rs`:583-598)—ignores `Expr::Not`, `Expr::Implies`, `Expr::Equiv`, `Expr::If`, `Expr::Let`, `Expr::Var`, etc.
