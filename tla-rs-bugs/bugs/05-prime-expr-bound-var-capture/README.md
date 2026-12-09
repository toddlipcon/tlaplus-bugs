# 05: `prime_expr` primes bound variables across `SetFilter`/quantifiers/`LET`/`FnDef` (`exit 0` false negatives)

- **Category:** Soundness Bug (False Negative via Bound-Variable Capture; unique to `tla-rs`)

## Summary

When priming an operator argument `Op(p) == p'` inside an `INSTANCE`, `prime_expr` walks into `SetFilter`, `SetMap`, `Exists`, `Forall`, `Choose`, `FnDef`, `Lambda`, and `Let` without tracking bound variable names. As a result, `{k \in 1..2 : k = x}` becomes `{k \in 1..2 : k' = x'}` (reading outer state variable `k' = 2` instead of binder `k`), and `\E x \in {5} : x = 5` becomes `\E x \in {5} : x' = 5` (reading outer `x' = 0`), pruning enabled transitions and silently exiting `0` on violated invariants.

## Reproduction

```bash
tla OuterP.tla --config OuterP.cfg
tla PrimeBoundCapture.tla --config PrimeBoundCapture.cfg
```

## Expected vs Actual

- **`OuterP.tla`:** `M!Helper` equals `{k \in 1..2 : k = x'} = {1}`, enabling `x' = 1` and violating `Inv == x = 0` (`tlc` exits `12`). `tla-rs` reads `OuterP`'s `k' = 2`, computes `{}`, drops the transition, and exits **`0`** (`Reachable states: 1`).
- **`PrimeBoundCapture.tla`:** `I!Check` evaluates `(\E x \in {5} : x = 5)' /\ y' = 1`, enabling `y' = 1` and violating `Inv == y = 0` (`tlc` exits `12`). `tla-rs` rewrites bound `x` to `x'` (`0 = 5 = FALSE`), drops the transition, and exits **`0`**.

## Root Cause

In `src/substitution.rs`:102-255 (`prime_expr`, called from `Expr::Prime(var)` at `src/eval/core.rs`:652-659): `prime_expr` recurses into `SetFilter` (line 148), `SetMap`, `Exists`, `Forall`, `Choose`, `ChooseUnbounded`, `FnDef`, `Lambda`, and `Let` (lines 148-168, 234) without recording bound variable names (unlike `prime_distribute` in `src/parser/expr.rs`). Thus bound names become `Expr::Prime(name)` and resolve against outer next-state variables (`src/eval/core.rs`:203-207).
