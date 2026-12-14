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

## Upstream Fix & Rollout Status

- **Released `v0.24.12` (crates.io `tla-checker` / GitHub Releases, `4bc7c52f`, 2026-12-09):** **Not rolled out** (still reproduces).
- **Upstream `main` (`c58cb4fb`, `0.24.13`, UNRELEASED):** **FIXED** by commit `b4439de` (*"accept an operator name as the SelectSeq test and SortSeq comparator (#388)"*, merged 2026-12-11, fixes `#212`). Verified empirically: `SortSeqErrMin` now reports `error: division by zero`. **Not yet published in any release.**
- **Local fuzzing fork (`b070151`):** Still reproduces.
