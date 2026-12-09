# 15: `Bags` `\sqsubseteq`/`BagIn` zero-count domain mismatch (same as TLC `20`) and silent `i64` wrap overflow

- **Category:** Wrong Evaluation / Standard Module `Bags` (zero-count matches TLC bug `20`; `i64` wrap overflow is unique to `tla-rs`)

## Summary

`tla-rs`'s `Bags` implementation has two issues:
1. Like TLC (`Bags.java`), `BagToSet` returns all `DOMAIN` keys (even with count `0`), while `BagIn` requires `count >= 1` and `\sqsubseteq` checks `c1 > c2` using `.unwrap_or(0)` without verifying `DOMAIN B1 \subseteq DOMAIN B2`.
2. Bag arithmetic (`\oplus`, `\ominus`, `BagUnion`, `BagOfAll`, `BagCardinality`) uses unchecked `i64` addition/subtraction instead of `checked_add`/`checked_sub`, silently wrapping `9223372036854775807 (+) 1` to `-9223372036854775808` (whereas regular `9223372036854775807 + 1` cleanly errors with integer overflow).

## Reproduction

```bash
tla BagsSqSubMin.tla --config BagsSqSubMin.cfg
tla BagsSqSubMin.tla --config InvBagInOnly.cfg
tla BagsAddOverflow.tla --config BagsAddOverflow.cfg
```

## Expected vs Actual

- **`BagsSqSubMin` (`InvZero` / `InvBagIn`):** Both violate `Bags.tla`:36, 86 (`tla-rs` exits **`1`** on each, matching TLC's bug `20` exit `151`).
- **`BagsAddOverflow`:** `Big \oplus 1` wraps silently to `x = -9223372036854775808`, violating `Inv == x > 0` (`exit 1`) instead of throwing an integer overflow error.

## Root Cause

In `src/eval/core.rs`:
- `Expr::BagToSet` (lines 1417-1421) returns all `f.keys()`, `Expr::BagIn` (lines 1432-1440) requires `*count >= 1`, and `Expr::SqSubseteq` (lines 1520-1540) compares `c1 > c2` via `.unwrap_or(0)` without a domain subset check.
- `BagAdd` (line 1460), `BagSub` (line 1481), `BagUnion` (line 1506), `BagOfAll` (line 1590), and `BagCardinality` (line 1613) perform unchecked `i64` `+`/`-` (contrast `Expr::Add` at lines 289-295).
