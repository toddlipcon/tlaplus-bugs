# 07: Multi-argument function application and `EXCEPT` omit tuple arity check

- **Category:** TLC Soundness Bug (Bogus `Next` Transitions, False `ENABLED`, Silent Out-of-Domain Evaluation/`EXCEPT`, and Crash)

## Summary

For multi-argument functions `[a \in S, b \in T |-> e]`, `DOMAIN` is the set of 2-tuples `S \X T`. However, `Tool.getFcnContext` and `FcnLambdaValue.apply`/`select` convert tuple arguments via `.toTuple()` and read the first `plen` components without checking `elems.length == plen`. Trailing tuple elements are silently discarded, causing bogus `Next` transitions, false `ENABLED`, silent out-of-domain function/`EXCEPT` evaluation (contradicting `FcnRcdValue`), and `ArrayIndexOutOfBoundsException` on short tuples.

## Reproduction

```bash
tlc -cleanup -noGenerateSpecTE TestFcnArity.tla
tlc -cleanup -noGenerateSpecTE -config TestFcnArityAll_InvNat.cfg TestFcnArityAll.tla
tlc -cleanup -noGenerateSpecTE -config TestFcnArityAll_InvLazy.cfg TestFcnArityAll.tla
tlc -cleanup -noGenerateSpecTE -config TestFcnArityAll_InvExcept.cfg TestFcnArityAll.tla
tlc -cleanup -noGenerateSpecTE -config TestFcnArityAll_InvEnabled.cfg TestFcnArityAll.tla
tlc -cleanup -noGenerateSpecTE -config TestFcnArityAll_InvRcd.cfg TestFcnArityAll.tla
tlc -cleanup -noGenerateSpecTE -config TestFcnArityAll_InvShort.cfg TestFcnArityAll.tla
```

## Expected vs Actual

- **`TestFcnArity.tla`:** `<<1, 2, 3>> \notin DOMAIN F`, so `F[<<1, 2, 3>>]` must fail with an out-of-domain error (`exit 75`). Instead, TLC ignores `3`, evaluates `x' = 1`, takes the illegal `x = 0 -> x = 1` transition, and exits **`12`** (`Invariant Inv is violated`).
- **`InvNat` / `InvLazy` / `InvExcept`:** All pass with exit **`0`**, evaluating out-of-domain `F[<<1, 2, 3>>]` and `H_ex[<<1, 2, 3>>]` while simultaneously proving `<<1, 2, 3>> \notin DOMAIN F`.
- **`InvEnabled`:** Exits **`12`** because `ENABLED` wrongly returns `TRUE`.
- **`InvRcd` (`FcnRcdValue`, mathematically identical to `InvLazy`):** Properly fails with exit **`75`** (`Attempted to apply function ... to argument <<1, 2, 3>>, which is not in the domain of the function.`).
- **`InvShort`:** Crashes with `ArrayIndexOutOfBoundsException: Index 1 out of bounds for length 1` (exit **`75`**).

## Root Cause

- `tlatools/org.lamport.tlatools/src/tlc2/tool/impl/Tool.java`:4022-4064 (`getFcnContext`, `plen > 1` branch) consumes `plen` elements from `argVal.toTuple()` without verifying `elems.length == plen`.
- `tlatools/org.lamport.tlatools/src/tlc2/value/impl/FcnLambdaValue.java`:211-253 (`apply`) and lines 329-363 (`select`) share the same missing `elems.length == plen` check (and line 201 returns `null` when `plen == 1 && isTuples[0]` with `argVal.size() != ids.length`).

## Upstream Fix & Rollout Status

- **Status:** Unfixed on upstream `tlaplus/tlaplus` `master` (`5b5eae3b`, 2026-12-13: 7/7 checks still reproduce), `v1.8.0` prerelease / `rolling`, `v1.7.4`, and baseline `40a7882d`. Partial unmerged PR `#1543` (opened 2026-12-10) adds `argVal.size() != ids.length` in `FcnLambdaValue.apply`.
