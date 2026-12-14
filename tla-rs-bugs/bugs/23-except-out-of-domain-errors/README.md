# 23: Out-of-domain `EXCEPT` on functions, sequences, and records raises runtime error

- **Category:** Wrong Rejection / Evaluation Semantics Error (unique to `tla-rs`)

## Summary

By TLA+ semantics (*Specifying Systems* Section 16.1.7), `[f EXCEPT ![a] = e]` equals `[x \in DOMAIN f |-> IF x = a THEN e ELSE f[x]]`, which leaves `f` unchanged when `a \notin DOMAIN f` (for functions, sequences, and records). `tla-rs` aborts with a runtime error on missing keys, out-of-range sequence indices, or absent record fields.

## Reproduction

```bash
tla ExceptOOD.tla --config ExceptOOD.cfg
```

## Expected vs Actual

- **Expected (TLC):** All three `EXCEPT` expressions leave `f`, `s`, and `r` unchanged, `Inv` holds, and TLC exits **`0`** (`Model checking completed. No error has been found.`).
- **Actual (`tla-rs`):** Exits **`1`** (`error: key 2 not in function domain`, `note: error occurred while evaluating Next`).

## Root Cause

In `src/eval/core.rs`:963-994 (`Expr::Except`), `get_nested` (line 973) and `update_nested_value` (`src/eval/helpers.rs`:513-576) return `Err(...)` when a function key (line 525), record field (line 546), or sequence index (`tuple_index`, line 561) is missing instead of returning the original value unchanged.

## Upstream Fix & Rollout Status

- **Upstream `fabracht/tla-rs` (`v0.24.12` released & `main @ c58cb4fb`):** **Unfixed** (still reproduces 100%).
- **Local fuzzing fork:** Fixed in commit `c4736b0`.
