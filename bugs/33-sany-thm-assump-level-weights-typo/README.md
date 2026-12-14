# 33: `ThmOrAssumpDefNode.levelCheck` self-assignment typo drops parameter weights on `INSTANCE` theorems/assumptions

- **Category:** SANY Level-Check Unsoundness & TLC Runtime NPE Crash

## Summary

`ThmOrAssumpDefNode.levelCheck` contains a copy-paste self-assignment typo (`this.weights[i] = this.weights[i];` instead of assigning `1`). For parameterized `INSTANCE` theorems and assumptions (`I(p) == INSTANCE ModThm2 WITH C <- p`), every parameter keeps weight `0`, causing SANY to assign `ConstantLevel` to `I(expr)!A` and `I(expr)!T` regardless of `expr`'s level.

## Reproduction

```bash
# Optional standalone SANY check (all exit 0 with 0 level errors!):
tla2sany -error-codes ThmWeightNext.tla
tla2sany -error-codes ThmWeightLive.tla
tla2sany -error-codes ThmWeightSet.tla

# Double-primed action `(I(x' = 1)!A)'` passes SANY and crashes TLC with NPE (exit 75):
tlc -cleanup -noGenerateSpecTE ThmWeightNext.tla

# Stuttering-sensitive `[]<>(I(x' = 1)!T)` passes SANY and runs in TLC (exit 13):
tlc -cleanup -noGenerateSpecTE ThmWeightLive.tla

# Temporal formula inside set `{I([](x = 0))!T}` passes both SANY and TLC silently (exit 0):
tlc -cleanup -noGenerateSpecTE ThmWeightSet.tla
```

## Expected vs Actual

- **Expected:** `(I(x' = 1)!A)'` is double-primed, `[]<>(I(x' = 1)!T)` applies `<>` to an action outside `<<...>>_v`, and `{I([](x = 0))!T}` places a temporal formula inside a set literal; SANY must reject all three with level errors (`tla2sany` non-zero, `tlc` exit `150`).
- **Actual:** `tla2sany -error-codes` exits **`0`** on all three modules; `tlc` crashes with a `NullPointerException` (`exit 75`) on `ThmWeightNext.tla`, checks stuttering-sensitive liveness (`exit 13`) on `ThmWeightLive.tla`, and passes `ThmWeightSet.tla` silently (`exit 0`).

## Root Cause

In `tlatools/org.lamport.tlatools/src/tla2sany/semantic/ThmOrAssumpDefNode.java`:438, 455-459 (`levelCheck`):
```java
this.weights[i] = this.weights[i];
```
Compare `OpDefNode.java`:1097-1101, which sets the parameter weight to `1` when the body's level depends on the parameter (line `438` in `ThmOrAssumpDefNode.java` also reallocates `this.isLeibnizArg` inside the loop).
