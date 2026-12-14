# 04: `LET` operator definitions dynamically capture caller parameters (`exit 0` false negative)

- **Category:** Soundness Bug (False Negative via Dynamic Scoping; unique to `tla-rs`)

## Summary

`LET F(y) == x + y` inside `Op1(x)` should close lexically over `Op1`'s parameter `x = 10`. Because `tla-rs` stores `LET` functions in `local_defs` without capturing their lexical environment, passing `F` to `Op2(G(_), x)` causes `F(1)` to read `Op2`'s `x = 99`, computing `100` instead of `11` and missing the `Inv == z /= 11` violation (`exit 0`).

## Reproduction

```bash
tla LexCaptureMin.tla --config LexCaptureMin.cfg
```

## Expected vs Actual

- **Expected (TLC):** `Op1(10)` evaluates `F(1) = 10 + 1 = 11`, violating `Inv == z /= 11` (`exit 12`).
- **Actual (`tla-rs`):** Transitions `z = 0 -> z = 100` and exits **`0`** (`Model checking complete. No errors found.`).

## Root Cause

In `src/eval/core.rs`:
- `Expr::Let` (lines 1638-1657) inserts `F` into `local_defs` (line 1640) as `(params, Arc<Expr>)` without capturing the enclosing lexical bindings (`x = 10`).
- `Expr::FnCall` (lines 859-891) binds `Op1`'s `x = 10` dynamically in `env` (lines 877-880); when `Op2(F, 99)` evaluates `G(1)` via `eval_substituted` (lines 859-865, 106-115), `Op2`'s substitution `x <- 99` overwrites `x` during `F(1)`.

## Upstream Fix & Rollout Status

- **Upstream `fabracht/tla-rs` (`v0.24.12` released & `main @ c58cb4fb`):** **Unfixed** (still reproduces 100%).
- **Local fuzzing fork:** Fixed in commit `f5c66f0`.
