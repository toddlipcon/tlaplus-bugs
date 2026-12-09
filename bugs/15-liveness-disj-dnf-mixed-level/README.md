# 15: `LNDisj.toDNF` merges `[]<>Action \/ []<>Temporal` into invalid mixed `[]<>(Action \/ Temporal)`

- **Category:** Internal Crash / Rejected Valid Properties (`EC.TLC_LIVE_WRONG_FORMULA_FORMAT`)

## Summary

Checking a conjunction of a valid `<>[]Action` property (`Prop1 == <>[][Next]_x`) and a valid `<>[]<>State` property (`Prop2 == <>[]<>(x = 0)`) crashes TLC during liveness DNF conversion, even though each property passes individually.

## Reproduction

```bash
tlc -cleanup -noGenerateSpecTE MixedTemporalDisj.tla
```

## Expected vs Actual

- **Expected:** Both `Prop1` and `Prop2` hold, so checking `PROPERTY Prop1 Prop2` together must succeed (`exit 0`).
- **Actual:** Exits **`255`** with `Error: Temporal formulas containing actions must be of forms <>[]A or []<>A.` (while checking `Prop1` or `Prop2` alone exits `0`).

## Root Cause

1. Negating `Prop1 /\ Prop2` produces `[]<>~[Next]_x \/ []<>[]~(x = 0)`.
2. `LNDisj.toDNF()` (`tlatools/org.lamport.tlatools/src/tlc2/tool/liveness/LNDisj.java`:186-218) calls `getAEBody()` (`LNAll.java`:84-90) on every disjunct regardless of level compatibility, merging `~[Next]_x` (`ActionLevel`) and `[]~(x = 0)` (`TemporalLevel`) into `[]<>(~[Next]_x \/ []~(x = 0))` (lines 195-216).
3. The merged `LNDisj` body has `getLevel() == TemporalLevel` and `containAction() == true`, causing `Liveness.classifyExpr` (`Liveness.java`:990-1007) to fail the `level <= ActionLevel` checks and abort at line 1006.
