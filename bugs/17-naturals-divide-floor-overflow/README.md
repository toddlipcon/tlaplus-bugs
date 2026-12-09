# 17: `Naturals.Divide` gives wrong floor division for negative numbers and misses `MIN_INT \div -1` overflow

- **Category:** Standard Module Bug (`Naturals` vs `Naturals.tla` axiom & `Integers` divergence; masked unless `-noGenerateSpecTE`)

## Summary

`Naturals.Divide` fails to decrement the quotient `q` when `n1 / n2 == 0` with opposite signs (returning `0` instead of `-1` for `(-1) \div 2` and `1 \div (-2)`), violating `a = b * (a \div b) + (a % b)`. It also lacks the `MIN_INT \div -1` overflow check present in `Integers.Divide`, silently wrapping `-2147483648 \div -1` to `-2147483648`. Remarkably, running `tlc` *without* `-noGenerateSpecTE` masks this bug because TLC implicitly loads `_TLCTrace` -> `TLCExt` -> `Integers`, overwriting `Naturals.Divide` in `TLARegistry`.

## Reproduction

```bash
# With -noGenerateSpecTE (uses Naturals.Divide, fails InvAxiom with exit 151):
tlc -noGenerateSpecTE -cleanup NatDivSimple.tla

# Without -noGenerateSpecTE (_TLCTrace loads Integers, masking the bug and exiting 0!):
tlc -cleanup NatDivSimple.tla

# MIN_INT \div -1 silent overflow (exits 0 with InvOverflow == (x[3] = MIN_INT)):
tlc -noGenerateSpecTE -cleanup -config NatDivOverflow.cfg NatDivBug.tla
```

## Expected vs Actual

- **`NatDivSimple.tla`:** `Naturals.tla`:28-32 specifies `a = b * (a \div b) + (a % b)` for `b > 0`, so `(-1) \div 2 = -1` and `(-1) % 2 = 1` (`2 * (-1) + 1 = -1`, expected exit `0`). With `-noGenerateSpecTE`, `Naturals.Divide` returns `0` (`2 * 0 + 1 = 1 # -1`) and exits **`151`** (`Error: The invariant of InvAxiom is equal to FALSE`).
- **`NatDivOverflow.cfg`:** `(-2147483648) \div (-1)` should throw `EC.TLC_MODULE_OVERFLOW` as `Integers.Divide` does (`exit 75`), yet `Naturals.Divide` silently wraps to `-2147483648` and `InvOverflow` exits **`0`**.

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/module/Naturals.java`:167-179 (`Divide`):
1. Line 176 (`if ((q < 0) && (q * n2 != n1)) q--;`) fails when `n1 / n2 == 0` with opposite signs (compare `Integers.java`:167).
2. Missing `-2147483648 \div -1` overflow check (`Integers.java`:160-163).
