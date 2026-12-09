# 21: `LiveCheck1` (`tlc -simulate`) omits `EAAction` edge checks, reporting false positives on LTL tautologies

- **Category:** TLC Soundness Bug (False Positive in Simulation Mode)

## Summary

In simulation mode (`tlc -simulate`), `LiveCheck1.checkSubcomponent` and `LiveCheck1.printErrorTrace` omit `currentPEM.EAAction` edge filtering when searching for `AEAction` (`[]<>`) cycles inside an `EAAction`-SCC. As a result, a chord edge (`0 -> 2`) that violates `EAAction` (`[~A]_x`) while satisfying `AEAction` (`<<A>>_x`) is accepted as part of the `EAAction` cycle, causing `tlc -simulate` to exit `13` (`Temporal properties were violated`) on pure LTL tautologies and valid temporal implications where BFS exits `0`.

## Reproduction

```bash
# BFS passes (exit 0):
tlc -cleanup -noGenerateSpecTE MinSimBug.tla
tlc -cleanup -noGenerateSpecTE MinSimReal.tla

# Simulation falsely reports violations (exit 13):
tlc -simulate num=50 -seed 1 -cleanup -noGenerateSpecTE MinSimBug.tla
tlc -simulate num=50 -seed 1 -cleanup -noGenerateSpecTE MinSimReal.tla
```

## Expected vs Actual

- **Expected:** `PropTaut == ([]<><<A>>_x) \/ (<>[][~A]_x)` is a pure temporal tautology (`exit 0`), and `PropValid` is valid on every behavior (`exit 0`). Even on the printed cycle `x = 0 -> x = 2 -> Back to state 1`, `<<A>>_x` (`0 -> 2`) executes infinitely often, so `PropTaut` is `TRUE`.
- **Actual:** `tlc -simulate num=50 -seed 1` exits **`13`** on both specs (`Error: Temporal properties were violated.`, omitting the property name and printing `x = 0 -> x = 2 -> Back to state 1`; under `JAVA_TOOL_OPTIONS="-ea"`, the worker thread throws `java.lang.AssertionError: Failed to determine property` at `Liveness.java`:1108).

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/liveness/LiveCheck1.java`:
1. `checkSccs1` (lines 883-910) builds SCCs using only `EAAction`-satisfying edges (lines 891-893).
2. `checkSubcomponent` (lines 724-800) scans for `AEAction` edges inside that `EAAction`-SCC (lines 744-760) checking only `num >= thirdNum` / `num == thirdNum` without checking `curNode.getCheckAction(slen, alen, i, currentPEM.EAAction)` (unlike BFS `LiveWorker.java`:1077, 1197).
3. `printErrorTrace` (lines 525-717, lines 568, 600, 620) similarly omits `currentPEM.EAAction`, returning `0 -> 2 -> 0`, on which `Liveness.findViolatedProperties` (`Liveness.java`:1078-1110) finds 0 violated properties.
