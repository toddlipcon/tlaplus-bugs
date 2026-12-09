# 14: `LiveWorker.bfsPostFix` ignores tableau index (`tidx`), printing non-violating traces and crashing with `-ea`

- **Category:** Liveness Counterexample Corruption & Crash (`AssertionError` with `-ea`, zero fairness/actions)

## Summary

`LiveWorker.bfsPostFix` is supposed to find a path in the `(state, tidx)` product graph back to `(state, tidx)`, but instead ignores `tidx` and explores edges across *all* tableau indices sharing the same state fingerprint `fp`. Even with zero fairness or action obligations, TLC short-circuits past a required `<>(x = 2)` visit, prints a non-violating counterexample `0 -> 1 -> 0 -> ...`, omits the violated property name, and crashes with `AssertionError` under `-ea`.

## Reproduction

```bash
# Default run (prints non-violating trace 0 -> 1 -> Back to state 1 and omits property name):
tlc -fp 0 -workers 1 -cleanup -noGenerateSpecTE LiveBfsTidx.tla

# With Java assertions enabled (crashes with AssertionError: Failed to determine property):
JAVA_TOOL_OPTIONS="-ea" tlc -fp 0 -workers 1 -cleanup -noGenerateSpecTE LiveBfsTidx.tla
```

## Expected vs Actual

- **Expected:** `Prop == ~([]<>((x = 1) /\ <>(x = 2)))` is violated by `0 -> 1 -> 2 -> 0 -> ...`, so TLC must print a trace visiting `x = 2` and report `Prop`.
- **Actual:**
  - Without `-ea`: exits `13` with `Error: Temporal properties were violated.` (property name missing!) and prints `State 1 (x = 0) -> State 2 (x = 1) -> Back to state 1`, which NEVER visits `x = 2` (so `Prop` actually holds on the printed trace!).
  - With `JAVA_TOOL_OPTIONS="-ea"`: exits **`1`** with `java.lang.AssertionError: Failed to determine property`.

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/liveness/LiveWorker.java`:1022-1118 (`bfsPostFix`), lines 1037-1055 fetch all tableau nodes for `curState` (`nodes = nodeTbl.getNodesByLoc(curLoc)`) and iterate `while (tloc != TableauNodePtrTable.END_MARKER)` (lines 1052-1107) over every `curTidx` at `curState`, enqueuing only `nextState` without `nextTidx` (lines 1099-1104) and marking the entire state fingerprint `setSeen(nodes1)`. This allows `bfsPostFix` to jump between incompatible tableau states at `x = 1` and take `1 -> 0` directly without visiting `x = 2`, causing `Liveness.findViolatedProperties` (`Liveness.java`:1078-1110) to find 0 violated properties and hit `assert violated.size() > 0` at line 1108.
