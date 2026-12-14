# 18: `is_operator_reference` treats 0-arg `QualifiedCall` as call-by-name, breaking `TLCSet` order and scoping

- **Category:** Wrong Evaluation / Scoping & Call-By-Name Bug (unique to `tla-rs`)

## Summary

A 0-parameter instance operator (`M!Tick`, `P(y)!Val`) denotes a value, not a higher-order operator. Because `is_operator_reference` returns `true` for any `Expr::QualifiedCall(_, _, args)` with `args.is_empty()`, passing `M!Tick` or `P(y)!Val` to an operator substitutes the unevaluated AST call-by-name into the callee body—double-evaluating side-effectful `TLCSet` (`x = 1 + 2 = 3`) and capturing `LET y == 99` (`x = 99`).

## Reproduction

```bash
tla QualCallByNameMin.tla --config QualCallByNameMin.cfg
tla QualCaptureTest.tla --config QualCaptureTest.cfg
```

## Expected vs Actual

- **`QualCallByNameMin.tla`:** `M!Tick` evaluates once to `1`, so `Double(1) = 2` (`tlc` exits `0`). `tla-rs` evaluates `M!Tick + M!Tick = 1 + 2 = 3` and exits **`1`** (`Invariant 0 (Inv) violated! State 0: x = 3`).
- **`QualCaptureTest.tla`:** `P(y)!Val` evaluates in `\E y \in {1}` to `1`, so `Foo(1) = 1` (`tlc` exits `0`). `tla-rs` substitutes `P(y)!Val` inside `LET y == 99`, evaluating `x = 99` and exiting **`1`** (`Invariant 0 (Inv) violated! State 0: x = 99`).

## Root Cause

`is_operator_reference` (`src/eval/ast_utils.rs`:230-243, line 237) returns `true` for any `Expr::QualifiedCall(_, _, args) if args.is_empty()` without checking whether the target operator actually takes parameters (unlike `Expr::Var` at line 239, which checks `!params.is_empty()`), routing `FnCall` (`src/eval/core.rs`:859-864) and `Let` (`1660-1662`) through call-by-name `eval_substituted` (lines 106-115).

## Upstream Fix & Rollout Status

- **Upstream `fabracht/tla-rs` (`v0.24.12` released & `main @ c58cb4fb`):** **Unfixed** (2/2 cases still reproduce).
- **Local fuzzing fork:** `QualCaptureTest` fixed in commit `f5c66f0`; `QualCallByNameMin` still reproduces.
