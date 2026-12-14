# 36: `MVPerms.permutationSubgroup` passes `-1` to `new Set(sz)` on empty `SYMMETRY {}`

- **Category:** TLC Internal Crash (`exit 255` `IllegalArgumentException`)

## Summary

Configuring `SYMMETRY Sym` with `Sym == {}` bypasses the `offenderCount` check in `Tool.getSymmetryPerms` because `argNodes.length == 0` and `values.size() == 0`. `MVPerms.permutationSubgroup` then computes `sz = enumerable.size() - 1 = -1` and passes `-1` to `new util.Set(sz)`, crashing TLC with `IllegalArgumentException` (`exit 255`).

## Reproduction

```bash
tlc -cleanup -noGenerateSpecTE SymEmpty.tla
```

## Expected vs Actual

- **Expected:** `SYMMETRY {}` is either treated as the trivial identity symmetry group or rejected with a clean user-facing spec error.
- **Actual:** TLC crashes with `exit 255` (`java.lang.IllegalArgumentException at util.Set.<init>(Set.java:89) at tlc2.value.impl.MVPerms.permutationSubgroup(MVPerms.java:21)`).

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/impl/Tool.java`:3866-3877 (`getSymmetryPerms`) and `tlatools/org.lamport.tlatools/src/tlc2/value/impl/MVPerms.java`:18-22 (`permutationSubgroup`):
- When `Sym == {}`, `argNodes` is empty and `values.size() == 0`, so `argNodes.length >= values.size()` leaves `offenderCount == 0`.
- `MVPerms.permutationSubgroup` computes `final int sz = enumerable.size() - 1;` (`-1`) and invokes `new Set(sz)`, failing `util/Set.java`:87-90 (`initialCapacity <= 0`).
