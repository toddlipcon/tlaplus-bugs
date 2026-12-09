# 32: Prime distribution/substitution corrupts non-recursive parameterized `LET F(a) == ...`

- **Category:** Wrong Rejection / Priming & Substitution Error (unique to `tla-rs`; distinct from bugs `05` and `22`)

## Summary

Parameterized `LET F(a) == body` is internally encoded using an inner `Expr::Let("_params", TupleLit([Var("a")]), body)`. When primed directly (`(LET F(a) == a + x IN F(1))'`) or via `INSTANCE WITH` (`v' = v`), both `prime_distribute` and `prime_expr` rewrite `_params` `Var("a")` into `Prime("a")` and wrap `F(1)` in `primed_application`, breaking `parameterized_let_op` and failing with `undefined variable 'F'`.

## Reproduction

```bash
tla ParamLetPrimeMin.tla --config ParamLetPrimeMin.cfg
tla MainInstLetParamMin2.tla --config MainInstLetParamMin2.cfg
```

## Expected vs Actual

- **Expected (TLC):** `ParamLetPrimeMin` reaches `x = 1` and violates `Inv` (`exit 12`); `MainInstLetParamMin2` passes (`exit 0`).
- **Actual (`tla-rs`):** Both fail with **`exit 1`** (`error: undefined variable 'F'`).

## Root Cause

Parameterized `LET F(a) == body` is encoded as `Expr::Let("F", Expr::Let("_params", TupleLit([Var("a")]), body), ...)` (`src/parser/primary.rs`:924-929). Both `prime_distribute` (`src/parser/expr.rs`:1094-1100) and `prime_expr` (`src/substitution.rs`:234) prime the binding including `_params`'s `TupleLit([Var("a")]) -> TupleLit([Prime("a")])`, causing `parameterized_let_op` (`src/eval/ast_utils.rs`:68-83) to return `None`, while lines 1147 / 167 wrap `FnCall("F", [1])` in `primed_application` (`src/substitution.rs`:88-100).
