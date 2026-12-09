# 13: `LiveWorker.dfsPostFix` backtrack loop ignores `EAAction`, printing bogus counterexamples and crashing under `-ea`

- **Category:** Liveness Counterexample Corruption & Crash (`AssertionError` with `-ea`)

## Summary

In `LiveWorker.dfsPostFix`, the forward DFS checks `curNode.getCheckAction(slen, alen, i, eaaction)` before traversing behavior-graph transitions, but the backtracking loop omits that check. When backtracking out of a dead end (`x = 3`), TLC takes an edge (`0 -> 1`) that violates `EAAction` (`~<<C>>_x`), printing a bogus counterexample on which `Prop` actually evaluates to `TRUE`, dropping the property name from the error message, and crashing with `AssertionError` when Java assertions (`-ea`) are enabled.

## Reproduction

```bash
# Default run (prints bogus counterexample 0 -> 1 -> 2 -> 0 and omits property name):
tlc -fp 0 -cleanup -noGenerateSpecTE LiveBT.tla

# With Java assertions enabled (crashes with AssertionError: Failed to determine property):
JAVA_TOOL_OPTIONS="-ea" tlc -fp 0 -cleanup -noGenerateSpecTE LiveBT.tla
```

## Expected vs Actual

- **Expected:** `Prop == ([]<><<A>>_x) => ([]<><<C>>_x)` is violated by the cycle `x = 1 <-> x = 2` (reached via `0 -> 2 -> 1 -> 2 -> ...`), so TLC should print a counterexample ending in the `1 <-> 2` cycle and name `Prop`.
- **Actual:**
  - Without `-ea`: exits `13` with `Error: Temporal properties were violated.` (no property name!) and prints `State 1 (x = 0) -> State 2 (x = 1) -> State 3 (x = 2) -> Back to state 1` — on which `<<C>>_x` (`0 -> 1`) and `<<A>>_x` (`1 -> 2`) both fire infinitely often, so `Prop` is `TRUE`!
  - With `JAVA_TOOL_OPTIONS="-ea"`: exits **`1`** with `java.lang.AssertionError: Failed to determine property`.

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/liveness/LiveWorker.java`:1197-1199 and 1247-1265 (`dfsPostFix`): the forward search checks `if (!curNode.getCheckAction(slen, alen, i, eaaction)) continue;` (line 1197), matching `checkComponent` (line 704) and `bfsPostFix` (line 1077). However, the backtracking loop (lines 1253-1264) only checks `if (tloc2 != -1 && !TableauNodePtrTable.isSeen(nodes2, tloc2))` without checking `EAAction`. Because `Prop` holds on the returned trace, `Liveness.findViolatedProperties` (`Liveness.java`:1078-1110) finds 0 violated properties and fails `assert violated.size() > 0` at line 1108.
