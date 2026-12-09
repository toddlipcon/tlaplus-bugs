# 22: `LiveCheck1$StateTraceResolver` ignores `fp`, printing impossible traces and blaming valid properties in `tlc -simulate`

- **Category:** Simulation Liveness Counterexample Corruption & Wrong Property Attribution

## Summary

In simulation mode (`tlc -simulate`), `LiveCheck1$StateTraceResolver.getState` completely ignores the requested state fingerprint `fp` and returns `stateTrace.elementAt(stateNum)`. Whenever the random simulation walk contains cycles or shortcuts, the `BEGraph` lasso diverges from linear `stateTrace` indices. TLC prints a corrupted trace containing impossible transitions (`x = 1 -> x = 0` blamed on `x = 1 /\ x' = 2`), hides the actually violated property (`PropViolated`), and falsely blames a property that holds on all behaviors (`PropActuallyHolds`).

## Reproduction

```bash
# BFS (correct: blames PropViolated with 0 -> 1 -> 2 -> 3 -> 4 -> 3 -> Back to state 1):
tlc -cleanup -noGenerateSpecTE StateTraceMisattr.tla

# Simulation (wrongly blames PropActuallyHolds and prints impossible transitions):
tlc -simulate num=20 -seed 1 -cleanup -noGenerateSpecTE StateTraceMisattr.tla
```

## Expected vs Actual

- **Expected:** From `x = 1`, the only enabled `Next` transition is `x' = 2`, and `WF_x(Next)` prevents infinite stuttering at `x = 1`, so `PropActuallyHolds == []((x = 1) => <>(x = 2))` holds on ALL behaviors of `Spec`. TLC must report `PropViolated` (`<>[](x # 4)`) with a valid `3 <-> 4` lasso.
- **Actual:** `tlc -simulate num=20 -seed 1` exits `13` reporting **`Error: Temporal property PropActuallyHolds was violated.`** (omitting `PropViolated`!) with the impossible trace `State 1 (x = 0) -> State 2 (x = 3) -> State 3 (x = 0) -> State 4 (x = 1) -> Back to state 1` (claiming `1 -> 0` came from `x = 1 /\ x' = 2`, and never mentioning `x = 4`). With `JAVA_TOOL_OPTIONS="-ea"`, the worker thread fails `assert fp == s.fingerPrint()` at `LiveCheck1.java`:1059.

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/liveness/LiveCheck1.java`:639-717 and 1054-1073:
`printErrorTrace` uses `StateTraceResolver` when `stateTrace` is non-empty (line 639). `StateTraceResolver.getState(fp, ..., stateNum)` (lines 1057-1072) ignores `fp` and `predecessor` and returns `stateTrace.elementAt(stateNum)`, assuming the `BEGraph` BFS prefix and cycle align linearly with `stateTrace[0..k]`. When the random walk revisits states, `StateTraceResolver` substitutes unrelated states and passes that corrupted trace to `Liveness.findViolatedProperties` (lines 694-696).
