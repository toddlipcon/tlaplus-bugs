# 25: `QualifiedCall` omits higher-order operator check, breaking `M!Apply(Inc, 5)`

- **Category:** Wrong Rejection / Higher-Order Instantiation Failure (unique to `tla-rs`)

## Summary

Passing a parameterized operator `Inc` as an argument to an instance-qualified higher-order operator `M!Apply(Inc, 5)` fails because `Expr::QualifiedCall` eagerly evaluates all arguments as value expressions instead of checking `is_operator_reference` and calling `eval_substituted`.

## Reproduction

```bash
tla QualHOMin.tla --config QualHOMin.cfg
```

## Expected vs Actual

- **Expected (TLC):** `M!Apply(Inc, 5)` evaluates `Inc(5) = 6`, `Inv` holds, and TLC exits **`0`**.
- **Actual (`tla-rs`):** Exits **`1`** (`error: undefined variable 'Inc'`).

## Root Cause

`src/eval/core.rs`:1789-1806 (static `QualifiedCall`) and lines 1861-1870 (parameterized `QualifiedCall`) only check `operator_primes_parameter` before eagerly evaluating all `args`, omitting the `is_operator_reference` + `eval_substituted` handling used by `Expr::FnCall` (`src/eval/core.rs`:859-865).

## Upstream Fix & Rollout Status

- **Upstream `fabracht/tla-rs` (`v0.24.12` released & `main @ c58cb4fb`):** **Unfixed** (still reproduces 100%).
- **Local fuzzing fork:** Fixed in commit `f5c66f0`.
