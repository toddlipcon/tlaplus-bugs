# 11: SANY `AssumeNode.levelCheck` dead code allows temporal instantiation of `CONSTANT` in `ASSUME`

- **Category:** SANY Level-Check Unsoundness

## Summary

A declared `CONSTANT C` appearing in an `ASSUME` statement of a module cannot be instantiated with a temporal-level (`TemporalLevel = 3`) formula such as `[](x = 0)`. Due to dead constraint code in `AssumeNode.levelCheck`, SANY silently accepts `INSTANCE M WITH C <- [](x = 0)` (whereas replacing `ASSUME C` with `THEOREM T == ASSUME C PROVE TRUE` causes SANY to reject it).

## Reproduction

```bash
tlc -cleanup -noGenerateSpecTE AssumeTemp.tla

# Optional standalone SANY check:
tla2sany -error-codes AssumeTemp.tla
```

## Expected vs Actual

- **Expected:** SANY rejects `INSTANCE M WITH C <- [](x = 0)` with `Level error in instantiating module 'M': The level of the expression or operator substituted for 'C' must be at most 2.` (`tlc` exit `150`, `tla2sany -error-codes` exit `4`).
- **Actual:** SANY exits `0` with 0 semantic/level errors and `tlc` exits **`0`** (`Model checking completed. No error has been found.`).

## Root Cause

In `tlatools/org.lamport.tlatools/src/tla2sany/semantic/AssumeNode.java`:104-128, `AssumeNode.levelCheck` calls `addTemporalLevelConstraintToConstants(this.levelParams, this.levelConstraints);`, but never populates `this.levelParams` or `this.levelConstraints`, and `AssumeNode` overrides `getLevelParams()` (lines 116-118) and `getLevelConstraints()` (lines 126-128) to return `this.assumeExpr.getLevelParams()` and `this.assumeExpr.getLevelConstraints()` directly. The call operates on empty, unread fields and is a complete no-op (unlike `AssumeProveNode.java`:277).
