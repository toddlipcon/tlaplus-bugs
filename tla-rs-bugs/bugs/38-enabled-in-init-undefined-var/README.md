# 38: `ENABLED Act` in `Init` fails with `undefined variable` even when `Act` reads no unprimed variables

- **Category:** Wrong Rejection / Evaluator Error on Valid `Init` Predicate (unique to `tla-rs`)

## Summary

`ENABLED Act` is a valid state predicate; when `Act == x' \in {1, 2} /\ x' > 10` references no unprimed variables, `ENABLED Act` evaluates to `FALSE` independently of `x`. However, `Expr::EnabledOp` eagerly reads every declared variable in `state_vars_in_scope()` from `env` to construct a full `State`, failing inside `Init` before `x` is bound.

## Reproduction

```bash
tla EnabledInitMin.tla --config EnabledInitMin.cfg
```

## Expected vs Actual

- **Expected (TLC):** Evaluates `ENABLED Act = FALSE`, sets `x = 0`, checks `Inv == x = 0`, and exits **`0`**.
- **Actual (`tla-rs`):** Exits **`1`** (`error: undefined variable 'x'`, `note: error occurred while evaluating Init`).

## Root Cause

`Expr::EnabledOp` (`src/eval/core.rs`:1738-1761, lines 1745-1752) eagerly iterates over every variable in `state_vars_in_scope()` and calls `env.get(var)` (`undefined_var_with_env`) to build a complete `State` before invoking `is_action_enabled`, failing whenever any `spec.vars` variable is not yet bound in `Init`.

## Upstream Fix & Rollout Status

- **Upstream `fabracht/tla-rs` (`v0.24.12` released & `main @ c58cb4fb`):** **Unfixed** (still reproduces 100%).
- **Local fuzzing fork:** Fixed in commit `0ab8f42`.
