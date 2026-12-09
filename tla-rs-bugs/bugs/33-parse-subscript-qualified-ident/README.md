# 33: `parse_subscript` rejects qualified subscripts `I!w` in `[][A]_I!w` and `WF_I!w(A)`

- **Category:** Wrong Rejection / Parser Error on Valid Subscript Syntax (unique to `tla-rs`)

## Summary

Qualified instance expressions such as `I!w` are valid action and fairness subscripts (`[][Act]_I!w`, `WF_I!w(Act)`). Because `parse_subscript` returns immediately after reading a single `Token::Ident`, any trailing `!w` fails to parse.

## Reproduction

```bash
tla SubscriptQualMin.tla --config SubscriptQualMin.cfg --check-liveness
tla WFQualMin.tla --config WFQualMin.cfg --check-liveness
```

## Expected vs Actual

- **Expected (TLC):** `SubscriptQualMin` checks `Prop` (violated at `x = 0`, `exit 13`) and `WFQualMin` passes (`exit 0`).
- **Actual (`tla-rs`):** Both fail at parse time (`exit 1`: `unexpected '!'`).

## Root Cause

`parse_subscript` (`src/parser/primary.rs`:653-658) matches `Token::Ident(_) => Ok(Expr::Var(self.expect_ident()?))` and returns immediately without calling `parse_postfix_ops` / `parse_qualified_suffix`, leaving `!w` unconsumed (unlike `parse_unchanged` at lines 748-750).
