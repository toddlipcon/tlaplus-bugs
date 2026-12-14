# 40: `substitution::substitute_expr` captures variables and corrupts `_params` in parameterized `LET G(a) == ...`

- **Category:** Soundness Bug (Silent False Negative via Substitution Variable Capture; unique to `tla-rs`, distinct from `04`, `08`, and `32`)

## Summary

Parameterized local operators (`LET G(a) == body IN ...`) are encoded in the AST as `Expr::Let("G", Expr::Let("_params", TupleLit([Var("a")]), body), ...)`. `substitution::substitute_expr` does not treat `"_params"` as a parameter binder, so when an `INSTANCE ... WITH` or higher-order operator substitution (`c <- a` or `F <- LAMBDA z : z + b`) captures the parameter name `a` or `b`, `tla-rs` substitutes directly into `G`'s body (and into `_params`) without alpha-renaming `G`'s parameter, silently missing invariant violations (`exit 0`).

## Reproduction

```bash
tla InstParamLetFN.tla --config InstParamLetFN.cfg
tla DirectHOParamLetFN.tla --config DirectHOParamLetFN.cfg
```

## Expected vs Actual

- **Expected (TLC):** `G`'s bound parameter `a` (or `b`) shadows the outer `a = 1` (or `b = 1`), so `I!Val = 1 + 10 = 11` (violating `Inv == I!Val # 11`) and `Op(LAMBDA z : z + b) = (1 + 1) + 10 = 12` (setting `x = 1` and violating `Inv == x = 0`), exiting `12`.
- **Actual (`tla-rs`):** Substitution captures `G`'s parameter, evaluating `G(10) = a + a = 20` (`InstParamLetFN`) and `(1 + b) + b = 21` (`DirectHOParamLetFN`), so both exit **`0`** (`Model checking complete. No errors found.`).

## Root Cause

In `src/eval/ast_utils.rs`:68-83 and `src/substitution.rs`:633-643 (`substitute_expr`, `Expr::Let`): `Expr::Let` does not recognize the synthetic `"_params"` wrapper binding `G`'s formal parameters, failing to exclude or alpha-rename bound parameter names via `substitute_bound` when applying substitutions into `G`'s body.
