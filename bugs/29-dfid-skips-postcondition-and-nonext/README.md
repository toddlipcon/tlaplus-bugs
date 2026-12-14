# 29: `DFIDModelChecker` silently skips `POSTCONDITION` and no-`NEXT` state-queue check

- **Category:** TLC Soundness Bug (False Negative: `tlc -dfid` exits `0` on violated `POSTCONDITION`)

## Summary

`DFIDModelChecker` never invokes `tool.checkPostCondition()` or `tool.checkPostConditionWithCounterExample(...)`, and when `tool.getActions().length == 0` (`INIT` without `NEXT`), it immediately reports success without checking `EC.TLC_STATES_AND_NO_NEXT_ACTION`. As a result, `tlc -dfid` silently exits `0` (*"Model checking completed. No error has been found."*) on violated `POSTCONDITION`s where BFS and Simulation exit `10`.

## Reproduction

```bash
# 1. PostDFIDMin: BFS and Simulation exit 10 (Postcondition is false); DFID exits 0!
tlc -cleanup -noGenerateSpecTE PostDFIDMin.tla
tlc -simulate num=5 -seed 1 -cleanup -noGenerateSpecTE PostDFIDMin.tla
tlc -dfid 10 -cleanup -noGenerateSpecTE PostDFIDMin.tla

# 2. PostDFIDInitOnly (INIT without NEXT): BFS exits 75; DFID exits 0!
tlc -deadlock -cleanup -noGenerateSpecTE PostDFIDInitOnly.tla
tlc -deadlock -dfid 5 -cleanup -noGenerateSpecTE PostDFIDInitOnly.tla
```

## Expected vs Actual

- **`PostDFIDMin.tla`:** `TLCGet("diameter")` is `2`, not `99`, so `PostFalse` is `FALSE`. BFS and `-simulate` exit **`10`** (`Error: Postcondition PostFalse ... is false.`), whereas `-dfid 10` exits **`0`** (`Model checking completed. No error has been found.`).
- **`PostDFIDInitOnly.tla`:** With `-deadlock`, BFS exits **`75`** (`Error: No next state actions defined to generate successor states from.`), whereas `-dfid 5` exits **`0`** without checking `Post` or flagging missing `Next`.

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/DFIDModelChecker.java`:
- Lines 135-141 (`actions.length == 0`): calls `this.reportSuccess()` (line 137) without checking `EC.TLC_STATES_AND_NO_NEXT_ACTION` (compare `ModelChecker.java`:242-253) and without calling `tool.checkPostCondition()`.
- Lines 170-185: sets `result = EC.NO_ERROR; this.reportSuccess();` (lines 171-172) without ever calling `tool.checkPostCondition()` or `tool.checkPostConditionWithCounterExample(...)` (contrast `ModelChecker.java`:163-167, 293 and `Simulator.java`:281, 342-354).

## Upstream Fix & Rollout Status

- **Status:** Unfixed on upstream `tlaplus/tlaplus` `master` (`5b5eae3b`, 2026-12-13), `v1.8.0` prerelease / `rolling`, `v1.7.4`, and baseline `40a7882d`. Tracked by open issue `#1522` (2026-11-27, DFID `POSTCONDITION`; no PR yet).
