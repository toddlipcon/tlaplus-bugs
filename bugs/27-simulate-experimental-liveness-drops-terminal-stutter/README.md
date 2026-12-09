# 27: `LiveCheck.checkTrace` (`Simulator.experimentalLiveness=true`) omits terminal-state stuttering (`exit 0` false negative)

- **Category:** TLC Soundness Bug (False Negative in Simulation Mode under `-Dtlc2.tool.Simulator.experimentalLiveness=true`)

## Summary

In `LiveCheck.checkTrace`, TLC inserts a stuttering self-loop `(tlcState, tlcState)` for every trace element `0 <= i < stateTrace.size() - 1`, but passes an empty successor set `new SetOfStates(0)` for the final state `lastState`. Because `lastState` (`x = 1`) has out-degree 0 in the behavior graph, `check0` finds no cycle and silently exits `0` on violated temporal properties.

## Reproduction

```bash
# BFS & default simulation detect the violation (exit 13):
tlc -cleanup -noGenerateSpecTE ExpSimWF.tla
tlc -workers 1 -simulate num=2 -depth 4 -cleanup -noGenerateSpecTE ExpSimWF.tla

# Experimental liveness simulation silently misses the violation (exit 0!):
JAVA_TOOL_OPTIONS="-Dtlc2.tool.Simulator.experimentalLiveness=true" \
  tlc -workers 1 -simulate num=2 -depth 4 -cleanup -noGenerateSpecTE ExpSimWF.tla
```

## Expected vs Actual

Every behavior transitions `x = 0 -> x = 1` and stutters forever at `x = 1`, violating `Prop == [](x = 1 => <>[](x = 2))` (expected exit `13`). Under `-Dtlc2.tool.Simulator.experimentalLiveness=true`, TLC prints `Checking temporal properties for the complete state space with 2 total distinct states`, `Finished checking temporal properties`, and exits **`0`**.

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/liveness/LiveCheck.java`:348-388 (`checkTrace`):
For `0 <= i < stateTrace.size() - 1` (lines 358-373), `checkTrace` inserts `tlcState` itself (`successors.put(tlcState);` at line 367) alongside `stateTrace.elementAt(i + 1)`. However, for `lastState` (lines 375-377), it calls:
```java
final TLCState lastState = stateTrace.elementAt(stateTrace.size() - 1);
addNextState(tool, lastState, lastState.fingerPrint(), new SetOfStates(0));
```
Omitting the stuttering self-loop leaves terminal states without cycles in the behavior graph.
