# 03: `SortSeq` silently swallows `EvalError` in comparator lambda

- **Category:** Soundness Bug (Swallowed Evaluation Error / `exit 0`; unique to `tla-rs`)

## Summary

When a `SortSeq` comparator lambda raises a runtime evaluation error (such as division by zero `a \div 0`), `tla-rs` catches `Err(_)` inside `slice::sort_by`, treats the comparison as `Ordering::Equal`, silently leaves the sequence unchanged, and exits `0`.

## Reproduction

```bash
tla SortSeqErrMin.tla --config SortSeqErrMin.cfg
```

## Expected vs Actual

- **Expected (TLC):** Fails with division by zero (`The second argument of \div is 0.`, `exit 75`).
- **Actual (`tla-rs`):** Silently ignores the `a \div 0` error, keeps `x = <<2, 1>>`, and exits **`0`** (`Model checking complete. No errors found.`).

## Root Cause

In `src/eval/core.rs`:1297-1324 (`Expr::SortSeq`), the comparator closure passed to `slice::sort_by` (lines 1312-1316) maps `Err(_) => std::cmp::Ordering::Equal`, silently swallowing any evaluation error.
