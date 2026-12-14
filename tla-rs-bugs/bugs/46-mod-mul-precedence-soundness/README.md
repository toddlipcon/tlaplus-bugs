# 46: `%` parsed at the same precedence as `*` and `\div` (`5 % 2 * 2 = 2` instead of `1`)

- **Category:** Soundness Bug / Parser Operator Precedence Mismatch (silent false negative & wrong evaluation; unique to `tla-rs`, distinct from `20`)
- **Discovered by:** FuzzTLA differential fuzzing campaign

## Summary

Per *Specifying Systems* Table 6, `*` and `\div` have precedence **13–13**, whereas `%` has lower precedence **10–11**. Therefore `5 % 2 * 2` parses as `5 % (2 * 2) = 5 % 4 = 1`. `tla-rs` instead parses `%` in `parse_multiplicative` at the same precedence as `*` (left-associatively), evaluating `(5 % 2) * 2 = 2` — violating the valid invariant `x = 1` and silently missing violations of `InvFN == x # 1` (`exit 0`).

## Reproduction

```bash
# False positive (valid invariant Inv == x = 1 fails because x evaluates to 2):
tla ModMulPrec.tla --config ModMulPrec.cfg

# Silent false negative (violated invariant InvFN == x # 1 exits 0!):
tla ModMulPrec.tla --config ModMulPrec_FN.cfg
```

## Expected vs Actual

- **Expected (TLC):** `5 % 2 * 2 = 5 % (2 * 2) = 1`, so `Inv` holds (`exit 0`) and `InvFN` is violated (`exit 12`).
- **Actual (`tla-rs` `v0.24.11`, `v0.24.12`, and `main @ c58cb4fb`):**
  - `ModMulPrec.cfg`: exits **`1`** (`Invariant 0 (Inv) violated!`, `x = 2`).
  - `ModMulPrec_FN.cfg`: exits **`0`** (`Model checking complete. No errors found.`), silently missing the violation!

## Root Cause

In `src/parser/expr.rs` (`parse_multiplicative`, around lines 479-547): `Token::Percent` (`%`) is parsed in the same precedence level as `Token::Star` (`*`) and `Token::Div` (`\div`), rather than in a lower precedence tier between additive/range and multiplicative operators per TLA+ Table 6 (`10–11` vs `13–13`).

## Upstream Fix & Rollout Status

- **Upstream `fabracht/tla-rs` (`v0.24.12` released & `main @ c58cb4fb`):** **Unfixed** (tracked in open issue `#465`).
- **Local fuzzing fork:** Fixed in commit `d128684`.
