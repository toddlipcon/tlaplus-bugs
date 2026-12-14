# 45: Symbolic `Seq(S)` membership (`\in`) fails when `Seq(S)` is returned by `FnCall` or `IF-THEN-ELSE`

- **Category:** Wrong Rejection / Evaluation Error on Supported Symbolic Set Membership (unique to `tla-rs`)

## Summary

While `<<1>> \in Seq({1, 2})` is supported as a symbolic membership test in `tla-rs`, wrapping `Seq({1, 2})` inside an operator definition `SeqOf(S) == Seq(S)` (`Expr::FnCall`) or a conditional `IF x = 0 THEN Seq({1, 2}) ELSE {<<1>>}` (`Expr::If`) bypasses `is_symbolic_set_expr`, causing `tla-rs` to try enumerating `Seq({1, 2})` and crash (`exit 1`).

## Reproduction

```bash
tla SymSetFnCall.tla --config SymSetMin.cfg
tla SymSetIf.tla --config SymSetMin.cfg
```

## Expected vs Actual

- **Expected (TLC):** Both `<<1>> \in SeqOf({1, 2})` and `<<1>> \in (IF x = 0 THEN Seq({1, 2}) ELSE {<<1>>})` evaluate cleanly as membership tests, yielding 2 distinct states (`exit 0`).
- **Actual (`tla-rs`):** Both specs exit **`1`** with `error: Seq(S) cannot be enumerated (infinite set); use for membership tests only` while evaluating `Next`.

## Root Cause

In `src/eval/core.rs`:279-282 (`Expr::In`) and `src/eval/helpers.rs`:117-130 (`is_symbolic_set_expr`) / `208-296` (`in_set_symbolic`): `is_symbolic_set_expr` only recognizes syntactic set expressions (`SeqSet`, `Powerset`, `FunctionSet`, `RecordSet`, `Union`/`Intersect`/`SetMinus`/`Cartesian`) and `Expr::Var` (`IntSet`), omitting `Expr::FnCall` and `Expr::If`. Consequently `in_set_symbolic` falls through to `eval(set_expr)` (line `290`) and fails evaluating `Expr::SeqSet`.
