# 05: `DFIDModelChecker` checkpoint recovery drops all initial states (false negative)

- **Category:** TLC Soundness Bug (False Negative in DFID Checkpoint Recovery)

## Summary

When Depth-First Iterative Deepening (`-dfid`) recovers from a checkpoint (`-recover`), `DFIDModelChecker.recover()` loads all previously seen states—including the initial states—into `theFPSet` *before* calling `doInit(false)`. Because `doInit` only populates `theInitStates` for states whose fingerprint returns `FPIntSet.NEW`, `theInitStates` ends up empty (`length = 0`). `DFIDWorker.getInit()` then immediately returns `-1`, and TLC exits `0` (`No error has been found`) without exploring any further states.

## Reproduction

```bash
# 1. Fresh DFID run finds the invariant violation at x = 3 (exits 12):
tlc -fp 0 -dfid 10 -cleanup -noGenerateSpecTE DFIDRec.tla

# 2. Force a checkpoint at level 2 (after x=0, x=1; before x=2, x=3), kill after "Checkpointing completed":
JAVA_TOOL_OPTIONS="-Dtlc2.TLCGlobals.chkpt=1" tlc -fp 0 -dfid 10 -noGenerateSpecTE -metadir chk_meta DFIDRec.tla

# 3. Recover from the checkpoint (exits 0, missing x = 2 and x = 3):
CHKDIR=$(find chk_meta -mindepth 1 -maxdepth 1 -type d | head -n 1)
tlc -fp 0 -dfid 10 -recover "$CHKDIR" -cleanup -noGenerateSpecTE DFIDRec.tla
```

## Expected vs Actual

- **Expected:** Fresh `-dfid 10` reaches `x = 3` (`0 -> 1 -> 2 -> 3`) and exits `12` (`Invariant Inv is violated`). Recovering from a level-2 checkpoint (`2` states examined: `x = 0`, `x = 1`) must resume exploration, reach `x = 2` and `x = 3`, and exit `12`.
- **Actual:** Recovered DFID prints:
  ```text
  Recovery completed. 2 states examined.
  Finished computing initial states: 1 states generated.
  Because TLC recovers from a previous checkpoint, only 0 of them require further exploration
  Starting level 2: 1 states generated, 2 distinct states found.
  Model checking completed. No error has been found.
  ```
  and exits **`0`** (also reporting a negative collision probability `val = -1.0842021724855044E-19` because `doInit` overwrites `numOfGenStates` to `1` while `theFPSet.size()` is `2`).

## Root Cause

1. `tlatools/org.lamport.tlatools/src/tlc2/tool/DFIDModelChecker.java`: `modelCheckImpl()` calls `this.recover()` (lines 87, 714-731), loading initial state fingerprints into `this.theFPSet`, and then calls `this.doInit(false)` (line 96).
2. `DFIDModelChecker.java` lines 298-303 and 341-349: `doInit()` only adds a state to `this.theInitStates` / `this.theInitFPs` when `this.theFPSet.setStatus(fp, FPIntSet.NEW) == FPIntSet.NEW`, shrinking `this.theInitStates` to length `0` (and overwriting `numOfGenStates` at line 279).
3. `tlatools/org.lamport.tlatools/src/tlc2/tool/DFIDWorker.java` lines 51, 73-89, 180-188: `initLen == 0` causes `getInit()` to return `-1` immediately, leaving `moreLevel == false`, so `DFIDModelChecker` (lines 203-221) terminates and reports success without exploring any states. (Additionally, `FPIntSet.Level` / `Leveled` and the DFID `level` loop counter are never checkpointed.)
