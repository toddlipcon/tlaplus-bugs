# 18: `TLC!ToString` omits `deepNormalize()`, breaking `x = y => ToString(x) = ToString(y)` and `/\` commutativity

- **Category:** Standard Module Bug (Non-Extensionality & Side-Effect Order Dependence)

## Summary

`TLC!ToString(v)` calls `v.toStringUnchecked()` without normalizing `v`. Because `RecordValue.toString` prints fields in internal creation order whereas `RecordValue.equals` mutates both records in-place via `normalize()`, evaluating `(r1 = r2) /\ (ToString(r1) = ToString(r2))` passes (`exit 0`), while reversing the conjuncts `(ToString(r1) = ToString(r2)) /\ (r1 = r2)` fails (`exit 12`)!

## Reproduction

```bash
tlc -cleanup -noGenerateSpecTE ToStringBug.tla                        # Inv2: exits 12!
tlc -cleanup -noGenerateSpecTE -config ToStringBug_Inv1.cfg ToStringBug.tla  # Inv1: exits 0!
```

## Expected vs Actual

`[b |-> 1, a |-> 2] = [a |-> 2, b |-> 1]` in TLA+, and `/\` is commutative, so both `Inv1` and `Inv2` should behave identically (`TLC.tla`:126 defines `ToString` purely on the value `v`).
- **`Inv1`:** Exits **`0`** because `r1 = r2` normalizes both records in-place before `ToString` runs.
- **`Inv2`:** Exits **`12`** (`Invariant Inv2 is violated by the initial state: x = 1`) because `ToString(r1)` returns `"[b |-> 1, a |-> 2]"` while `ToString(r2)` returns `"[a |-> 2, b |-> 1]"`.

## Root Cause

- `tlatools/org.lamport.tlatools/src/tlc2/module/TLC.java`:104-107: `ToString` calls `v.toStringUnchecked()` without `deepCopy()` + `deepNormalize()` (unlike `Print`/`PrintT` at lines 65-68, 88-89).
- `tlatools/org.lamport.tlatools/src/tlc2/value/impl/RecordValue.java`:781-797: `toString` reads `snapshot()` field order without `normalize()`, whereas `RecordValue.equals` (lines 351-352) mutates both records via `normalize()`.
