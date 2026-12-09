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
