# 44: Finite set intersection (`\cap`) and difference (`\`) with `STRING` fail in default mode

- **Category:** Wrong Rejection / Evaluation Error on Valid Finite Set Operations (unique to `tla-rs`)

## Summary

Even though `{"a"} \cap STRING = {"a"}` and `{"a"} \ STRING = {}` have finite left-hand sides and only require testing `x \in STRING` per element, `tla-rs` attempts to enumerate `STRING` on both `\cap` and `\` and rejects the specification with `cannot enumerate the infinite set STRING` (`exit 1`).

## Reproduction

```bash
tla StringSetOpsMin.tla --config StringSetOpsMin.cfg
```

## Expected vs Actual

- **Expected (TLC):** `{"a"} \cap STRING = {"a"}` in `Init` and `{"a"} \ STRING = {}` in `Next` both evaluate cleanly across 2 distinct states and satisfy `Inv` (`exit 0`).
- **Actual (`tla-rs`):** Exits **`1`** with `error: cannot enumerate the infinite set STRING` while evaluating `Init`.

## Root Cause

In `src/stdlib.rs`:11, `STRING` binds to `Value::IntSet(IntDomain::String)` in default mode, and `src/eval/core.rs`:518-528 (`Expr::Intersect` and `Expr::SetMinus`) calls `eval_set` on both operands rather than testing elements of a finite operand with `IntDomain::contains` when the other operand is a symbolic infinite `IntSet`.
