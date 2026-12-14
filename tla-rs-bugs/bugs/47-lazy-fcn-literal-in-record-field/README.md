# 47: Eager function-literal evaluation in unused record field crashes on unapplied body

- **Category:** Wrong Rejection / Evaluation Error (unique to `tla-rs`, distinct from `43`)
- **Discovered by:** FuzzTLA differential fuzzing campaign

## Summary

In `[a |-> [k \in {1} |-> [m \in {1} |-> m][2]], b |-> FALSE]["b"] => FALSE`, field `"a"` is never selected and its inner function literal is never applied. TLC propagates `EvalControl.KeepLazy` through `OPCODE_fa` (`["b"]`) into record construction, keeping `[k \in {1} |-> ...]` as a lazy `FcnLambdaValue` so the invariant passes (`exit 0`). `tla-rs` eagerly evaluates every function literal inside the record before indexing `["b"]`, crashing with `key 2 not in function domain` (`exit 1`).

## Reproduction

```bash
tla Bug1LazyFuncInRecord.tla --config Bug1LazyFuncInRecord.cfg
```

## Expected vs Actual

- **Expected (TLC):** Field `"b"` evaluates to `FALSE`, `FALSE => FALSE` is `TRUE`, and checking completes with `exit 0` (`1` distinct state).
- **Actual (`tla-rs` `v0.24.11`, `v0.24.12`, and `main @ c58cb4fb`):** Exits **`1`** with `error: key 2 not in function domain`.

## Root Cause

In `src/eval/core.rs`: record construction (`Expr::RecordLit`) and function construction (`Expr::FnDef`) eagerly materialize all finite-domain function literals into `Value::Fn`, without lazy/partial field or function-body deferral when only another field (`["b"]`) is projected.

## Upstream Fix & Rollout Status

- **Upstream `fabracht/tla-rs` (`v0.24.12` released & `main @ c58cb4fb`):** **Unfixed** (still reproduces on `main @ c58cb4fb` even after PR `#307` `0872114`).
- **Local fuzzing fork:** Fixed in commit `7410268`.
