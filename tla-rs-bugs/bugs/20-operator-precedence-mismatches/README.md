# 20: Operator precedence mismatches (`-2^2 = 4`, `\cup` vs `\X`, `1..2 \cup 3..4` parse error)

- **Category:** Parser / Wrong Evaluation & Parse Failure on Valid TLA+ (unique to `tla-rs`)

## Summary

Per *Specifying Systems* Table 6, `^` (14–14) binds tighter than unary `-` (12–12), `\X` (10–13) binds tighter than `..` (9–9), and `..` (9–9) binds tighter than `\cup`/`\cap`/`\` (8–8). `tla-rs` parses unary `-` tighter than `^` (`-2 ^ 2` becomes `(-2)^2 = 4`), treats `\X` at the same precedence as `\cup`, and wraps `parse_additive` inside `parse_range`, causing `(1..2 \cup 3..4)` to fail to parse.

## Reproduction

```bash
tla PrecEvalMin.tla --config PrecEvalMin.cfg --continue
tla PrecRangeCupMin.tla --config PrecRangeCupMin.cfg
```

## Expected vs Actual

- **Expected (TLC):** Both specs pass (`exit 0`).
- **Actual (`tla-rs`):**
  - `PrecEvalMin.tla --continue`: exits **`1`** (`2 violation(s) found across 1 states`: both `InvNegPow` and `InvTimesCup` fail).
  - `PrecRangeCupMin.tla`: exits **`1`** (`INVARIANT 'Inv' is defined, but its definition did not parse: ... unexpected '..'`).

## Root Cause

In `src/parser/expr.rs`:445-625:
1. `parse_exponential` (lines 583-592) calls `parse_unary()` (lines 594-625), giving unary `-` higher precedence than `^`.
2. `parse_additive` (lines 456-537) includes `Token::Times` (`\X`) in the same loop as `Token::Union` / `Token::Intersect` / `Token::SetMinus` / `Token::Plus` / `Token::Minus`.
3. `parse_range` (lines 445-454) calls `parse_additive()` inside `..`, giving `..` lower precedence than `\cup` and `\`.

## Upstream Fix & Rollout Status

- **Released `v0.24.12` (crates.io `tla-checker` / GitHub Releases, `4bc7c52f`, 2026-12-09):** **Not rolled out** (2/2 cases still reproduce).
- **Upstream `main` (`c58cb4fb`, `0.24.13`, UNRELEASED):** **PARTIALLY FIXED**:
  - `-2 ^ 2` (`InvNegPow`) **FIXED** by commit `84dd738` (*"parse user-defined infix operators named by symbols (#466)"*, merged 2026-12-12, **not yet released**).
  - `\cup`/`\X` (`InvTimesCup`) and `1..2 \cup 3..4` (`PrecRangeCupMin`) **STILL REPRODUCE** on `main @ c58cb4fb` (independently hit by FuzzTLA as a soundness false negative via `\` vs `\X` in `Next`; related `%` vs `*` is Bug `46` / open issue `#465`).
- **Local fuzzing fork:** `\X`/`..` vs `\cup`/`\cap`/`\` fixed in commit `dc39693`; `-2 ^ 2` still reproduces locally.
