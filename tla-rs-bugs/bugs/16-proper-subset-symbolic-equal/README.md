# 16: `ProperSubset` (`\subset`) returns `TRUE` on equal symbolic/structural sets

- **Category:** Wrong Evaluation / Operator Semantics (unique to `tla-rs`)

## Summary

Proper subset `A \subset B` requires `A \subseteq B /\ A # B`. When `B` is a symbolic set expression (`SUBSET S`, `[a : S]`, `[S -> T]`, `S \X T`), `tla-rs` checks only `A \subseteq B` without verifying `A # B`, returning `TRUE` even when `A = B`.

## Reproduction

```bash
tla ProperSubsetMin.tla --config ProperSubsetMin.cfg
```

## Expected vs Actual

- **Expected:** `SUBSET {1} = SUBSET {1}`, `{[a |-> 1]} = [a : {1}]`, `{[k \in {1} |-> 1]} = [{1} -> {1}]`, and `{<<1, 2>>} = {1} \X {2}`, so `A \subset B` is `FALSE` and all 4 invariants hold (`exit 0`). (Note: TLC does not implement `\subset` and rejects it in SANY; `tla-rs` `SYNTAX_STATUS.md:56` documents `\subset` as fully implemented.)
- **Actual (`tla-rs`):** Evaluates `A \subset B` to `TRUE` on equal `SUBSET`, `[a : S]`, and `[S -> T]` sets and exits **`1`** (`Invariant 0 (InvPow) violated!`, and `--continue` reports `3 violation(s) found across 1 states` for `InvPow`, `InvRec`, and `InvFn`).

## Root Cause

In `src/eval/core.rs`:568-584 (`Expr::ProperSubset`), when `is_symbolic_set_expr(r, env, defs)?` is true (lines 569-577), the handler executes the identical membership check as `Expr::Subset` (lines 551-559) and returns `Ok(Value::Bool(true))` without checking strict inequality (`ls != rs` / witness in `r \ l`).
