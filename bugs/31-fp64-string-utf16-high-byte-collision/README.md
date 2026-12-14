# 31: `FP64.Extend(long, String)` drops high UTF-16 bytes (`& 0xFF`), causing fingerprint collisions

- **Category:** TLC Soundness Bug (State-Space Fingerprint Collision & Silent False Negative)

## Summary

`StringValue.fingerPrint` hashes Java `char` values via `FP64.Extend(long fp, String s)`, which masks each 16-bit UTF-16 `char` with `& 0xFF` and discards its high 8 bits (`bits 8..15`). Any two strings of equal length whose UTF-16 code units agree mod 256 (such as `"A"` = `U+0041` and `"Ł"` = `U+0141`) produce identical 64-bit fingerprints. TLC treats `x = "Ł"` as already visited, skips the transition to `"boom"`, and exits `0` on a violated invariant.

## Reproduction

```bash
tlc -cleanup -noGenerateSpecTE FpAsciiUnicode.tla
```

## Expected vs Actual

- **Expected:** `"A"` and `"Ł"` are distinct strings (`"A" -> "Ł" -> "boom"`), so 3 distinct states are explored and `Inv == x /= "boom"` is violated (exit `12`).
- **Actual:** TLC computes identical fingerprints for `"A"` and `"Ł"`, prunes `x = "Ł"`, reports `2 states generated, 1 distinct states found`, and exits **`0`** (`Model checking completed. No error has been found.`).

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/value/impl/StringValue.java`:192-197 (`fingerPrint`) and `tlatools/org.lamport.tlatools/src/tlc2/util/FP64.java`:61-82 (`Extend(long, String)` and `Extend(long, char[], int, int)`):
```java
char c = s.charAt(i);
fp = ((fp >>> 8) ^ (mod[(((int) c) ^ ((int) fp)) & mask]));
```
where `mask = 0xFF`, discarding the upper 8 bits of every `char`.

## Upstream Fix & Rollout Status

- **Status:** Unfixed on upstream `tlaplus/tlaplus` `master` (`5b5eae3b`, 2026-12-13), `v1.8.0` prerelease / `rolling`, `v1.7.4`, and baseline `40a7882d`. Tracked by open issue `#1538` (2026-12-10; no PR yet; broader `#1076`).
