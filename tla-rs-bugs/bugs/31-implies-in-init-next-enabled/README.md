# 31: Action/`Init`/`ENABLED` evaluator fails on valid implication `=>` containing variable bindings

- **Category:** Wrong Rejection / Action & Init Evaluator Error (unique to `tla-rs`)

## Summary

When an implication `A => B` constrains a state or next-state variable on the consequent (`(x = 0 => UNCHANGED x)`, `(y = 0 => x = 1)`, or `ENABLED ((x = 0 => x' = 1) /\ y' = 0)`), `walk_inner` lacks an `Expr::Implies` handler and evaluates the entire implication as a boolean predicate before the consequent variable is bound, failing with `undefined variable` (and `TLA_ENGINE=inference` finds 0 initial states on `ImpInitMin`).

## Reproduction

```bash
tla ImpActionMin.tla --config ImpActionMin.cfg
tla ImpInitMin.tla --config ImpInitMin.cfg
tla ImpliesTest.tla --config ImpliesTest_En.cfg
```

## Expected vs Actual

- **Expected (TLC):** `ImpActionMin` passes (`exit 0`); `ImpInitMin` and `ImpliesTest_En` reach `x = 1` and violate `Inv`/`Inv_Not1` (`exit 12`).
- **Actual (`tla-rs`):**
  - `ImpActionMin`: exits **`1`** (`error: undefined variable 'x'`).
  - `ImpInitMin`: exits **`1`** (`error: undefined variable 'x'`; `TLA_ENGINE=inference` exits **`1`** `no initial states found`).
  - `ImpliesTest_En`: exits **`1`** (`error: undefined variable 'x'`).

## Root Cause

`walk_inner` (`src/eval/walk.rs`:346-468) omits an `Expr::Implies(lhs, rhs)` arm and falls through to `_ => walk_bool` (line 467) -> `eval_bool` (lines 626-638) before consequent bindings are added to `env`. Likewise, `infer_init_candidates::collect` (`src/eval/init.rs`:89-143) omits `Expr::Implies`.

## Upstream Fix & Rollout Status

- **Released `v0.24.12` (crates.io `tla-checker` / GitHub Releases, `4bc7c52f`, 2026-12-09):** **Not rolled out** (4/4 cases still reproduce).
- **Upstream `main` (`c58cb4fb`, `0.24.13`, UNRELEASED):** **PARTIALLY FIXED (3/4 fixed)**:
  - Walk `Next`, walk `Init`, and `ENABLED` (`ImpActionMin`, `ImpInitMin`, `ImpliesTest_En`) **FIXED** by commit `3d9db21` (*"take equalities under implication as assignments (#453)"*, merged 2026-12-10, fixes `#290`, **not yet released**).
  - `TLA_ENGINE=inference` (`ImpInitMin`) **STILL REPROS** (`no initial states found`; tracked in open issue `#464`).
- **Local fuzzing fork (`b070151`):** Still reproduces (4/4).
