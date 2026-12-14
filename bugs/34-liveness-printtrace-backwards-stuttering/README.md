# 34: `LiveWorker.printTrace` prints duplicate state and backwards `"State 3: Stuttering"` when postfix closes via stuttering

- **Category:** TLC Liveness Counterexample Trace Corruption

## Summary

When `LiveWorker.bfsPostFix` closes back to `(cycleState, tidx1)` via a stuttering step `(cycleState, tidx2) -> (cycleState, tidx1)` across distinct tableau nodes, `postfix[0]` retains a duplicate of `cycleState.fingerPrint()` after `removeLastIf`. `LiveWorker.printTrace` then appends a duplicate `State 4 = (x = 0, y = 1)` (same as `State 2`) and interprets it as stuttering at `cycleState`, printing backwards `"State 3: Stuttering"` (`cycleState.stateNumber = 2`, 1-based `3`) even though `WF_<<x, y>>(A0)` forbids stuttering at `(0, 1)`.

## Reproduction

```bash
# Pass -fp 0 for deterministic fingerprinting / trace reproduction:
tlc -fp 0 -cleanup -noGenerateSpecTE LiveStutterTrace.tla
```

## Expected vs Actual

- **Expected:** `Prop` is violated by the fair cycle `State 2 (x = 0, y = 1) -> State 3 (x = 2, y = 1) -> Back to state 2`. Under `WF_<<x, y>>(A0)`, stuttering forever at `(0, 1)` or `(2, 1)` is invalid because `A0` is continuously enabled.
- **Actual:** TLC exits `13` and prints a corrupted trace ending in:
  ```text
  State 1: <Initial predicate> (x = 2, y = 0)
  State 2: <A1 ...> (x = 0, y = 1)
  State 3: <A0 ...> (x = 2, y = 1)
  State 4: <A0 ...> (x = 0, y = 1)
  State 3: Stuttering
  ```

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/liveness/LiveWorker.java`:909-921, 958-1000, `tlc2/util/LongVec.java`:184-189, and `tlc2/output/StatePrinter.java`:130-133:
- `bfsPostFix` (`LiveWorker.java`:1069) only skips `(curState == nextState && curTidx == nextTidx)`, allowing `(cycleState, tidx2) -> (cycleState, tidx1)` to push `cycleState.fingerPrint()` onto `postfix[0]` while `cycleStack` puts `cycleState` at the tail.
- `LiveWorker.java`:962 (`postfix.pack().removeLastIf(cycleState.fingerPrint())`) strips only the last element, leaving `postfix[0]` to be appended as `State 4`.
- `LiveWorker.java`:980, 998-999 then trigger `if (sinfo.fingerPrint() == cycleState.fingerPrint())` and call `StatePrinter.printStutteringState((int) cycleState.stateNumber)` (`stateNumber = 2` -> `"State 3: Stuttering"`).
