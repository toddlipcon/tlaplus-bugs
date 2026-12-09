# 26: `LiveCheck1.constructBEGraph` drops step-0 tableau stuttering and truncates suffixes on revisits (`tlc -simulate` false negatives)

- **Category:** TLC Soundness Bug (False Negatives in Simulation Mode: `tlc -simulate` exits `0` on violated liveness properties)

## Summary

Two bugs in `LiveCheck1.constructBEGraph` cause `tlc -simulate` to silently miss violated temporal properties (`exit 0`):
1. **1-state stuttering traces (`SimTabWF`):** `SimulationWorker.getTrace` strips consecutive identical states, yielding `stateTrace.size() == 1`. At `i = 0`, `constructBEGraph` only creates `BTGraphNode`s for initial tableau nodes and never expands non-initial tableau nodes via `addNodesForStut`, failing to detect stuttering violations on 1-state traces.
2. **State revisits (`SimSuffixDropWF`):** When `constructBEGraph` walks `stateTrace` and encounters an already-created `(destStateFP, tnode1)` pair (`destNode != null`), it omits `destNodes.addElement(destNode)`. Whenever a simulated path revisits a previously seen `(state, tnode)` (e.g., `0 -> k -> 0`), `srcNodes` becomes empty and the entire remaining trace suffix (including `x = 50` stuttering forever) is silently dropped.

## Reproduction

```bash
# 1. SimTabWF: BFS exits 13; simulation exits 0!
tlc -cleanup -noGenerateSpecTE SimTabWF.tla
tlc -workers 1 -simulate num=5 -depth 5 -cleanup -noGenerateSpecTE SimTabWF.tla

# 2. SimSuffixDropWF: BFS exits 13; simulation with -seed 2 visits x = 50 and stutters to depth 200 yet exits 0!
tlc -cleanup -noGenerateSpecTE SimSuffixDropWF.tla
tlc -workers 1 -simulate num=1 -depth 200 -seed 2 -cleanup -noGenerateSpecTE SimSuffixDropWF.tla
```

## Expected vs Actual

- **`SimTabWF.tla`:** `x = 0` stutters forever, violating `Prop == [](x = 0 => <>[](x = 1))` (BFS exits `13`). Simulation exits **`0`** (`26 states checked, 5 traces generated`, no error found).
- **`SimSuffixDropWF.tla`:** Under `-seed 2`, simulation visits `x = 50` by state 66 and stutters at `x = 50` through depth 200, violating `Prop == [](x = 50 => <>[](x = 51))` (BFS exits `13`), yet simulation exits **`0`** (`1818 states checked, 1 traces generated`).

## Root Cause

1. `tlatools/org.lamport.tlatools/src/tlc2/tool/SimulationWorker.java`:777-804 (`getTrace`) strips finite stuttering (`t.equals(s)`). In `tlc2/tool/liveness/LiveCheck1.java`:163-189 (`constructBEGraph`), lines 168-177 only allocate `BTGraphNode`s for initial tableau nodes (`0 <= i < initCnt`), and lines 178-189 only add stuttering transitions if `destNode != null` instead of expanding non-initial tableau nodes via `addNodesForStut` (compare `LiveCheck1.addInitState` at lines 267-278, 373-393).
2. `LiveCheck1.java`:190-239: lines 203-213 only append `destNode` to `destNodes` inside `if (destNode == null)` (line 208), skipping `destNodes.addElement(destNode)` in the `else` branch (lines 211-213). When a trace revisits `(state, tnode)`, `srcNodes = destNodes` (line 237) becomes empty and the rest of the trace is ignored.
