# 07: `Cardinality` optimization on `SUBSET` casts negative bounds to `usize` and saturates `< 0` (`exit 0` false negative)

- **Category:** Soundness Bug (False Negative & Wrong Set Comprehension Evaluation; unique to `tla-rs`)

## Summary

The combinatorics fast-path for `{S \in SUBSET T : Cardinality(S) ...}` casts signed `i64` bounds to `usize` via `n as usize` (turning `-1` into `usize::MAX`), truncates `rhs / 2` toward zero (`-1 / 2 = 0`), and uses `0.saturating_sub(1) = 0` for `Cardinality(S) < 0`. Consequently `{s \in SUBSET {1} : Cardinality(s) < 0}` returns `{{}}`, `{... : Cardinality(s) <= -1}` returns `SUBSET {1}`, and `{... : Cardinality(s) * 2 > -1}` omits `{}`, causing `CombCardBug` to silently exit `0` on violated `Inv`.

## Reproduction

```bash
tla CombCardBug.tla --config CombCardBug.cfg
tla CardNeg32Min.tla --config CardNeg32Min.cfg --continue
```

## Expected vs Actual

- **`CombCardBug.tla`:** Mathematically `x = {}`, `y = {}`, and `z = {{}, {1}}`, so `Inv` is violated (`tlc` exits `12`). `tla-rs` evaluates `x = {{}}`, `y = SUBSET {1}`, `z = {{1}}`, and silently exits **`0`** (`Model checking complete. No errors found.`).
- **`CardNeg32Min.tla`:** Every subset has `Cardinality(S) \in 0..2`, so all 4 invariants hold (`tlc` exits `0`). `tla-rs --continue` exits **`1`** with `4 violation(s) found across 1 states`.

## Root Cause

In `src/eval/combinatorics.rs`:70-126 (`detect_cardinality_constraint`) and lines 168-177 (`generate_subsets_with_constraint`):
1. Signed `i64` bounds are cast unchecked via `n as usize` (lines 73, 75, 90, 92, 99, 101, 108, 111, 118, 120), turning `-1` into `usize::MAX`.
2. Multiplication `Cardinality(S) * 2 > rhs` computes `rhs / 2` (line 82), truncating `-1 / 2 = 0` into `GreaterThan(0)`.
3. `CardinalityConstraint::LessThan(0)` computes `(0, 0.saturating_sub(1))` = `(0, 0)` (line 172), including `{}` in `0..=0`.
