# 02: Double priming (`(x')'`, `UNCHANGED x'`, `Op(x')`) is silently accepted and collapsed

- **Category:** Soundness Bug (Level-Checking Unsoundness; shares semantic rule with TLC bug `12`, distinct mechanism)

## Summary

In TLA+, `(e)'` and `UNCHANGED e` require `e` to be at most state-level (level 1). `tla-rs` neither rejects action-level arguments inside `'` / `UNCHANGED` nor flags double-primed expressions `(x')'`, instead treating `'` as idempotent on `Expr::Prime` and evaluating `UNCHANGED x'` as `x' = x'` (`TRUE`) even while `x` changes.

## Reproduction

```bash
tla DoublePrimeMin.tla --config DoublePrimeMin.cfg
```

## Expected vs Actual

- **Expected (TLC):** SANY rejects `Unch(x')`, `Op(x')`, and `(x')'` with level errors (`exit 150`).
- **Actual (`tla-rs`):** Silently accepts `Next`, evaluates `UNCHANGED x'` to `TRUE` as `x` transitions `0 -> 1`, and exits **`1`** (`Invariant 0 (Inv) violated!`).

## Root Cause

`src/parser/expr.rs`:960 (`Prime(v) => Prime(v.clone())`) and `src/substitution.rs`:108 (`Expr::Prime(_) => expr.clone()`) treat `'` as idempotent on `Expr::Prime` without level checking, and `substitute_unchanged` (`src/substitution.rs`:260-280, line 268) rewrites `UNCHANGED x'` into `prime_expr(x') = x'`, i.e. `x' = x'`.
