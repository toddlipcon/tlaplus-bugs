# 06: Tableau liveness checkpoint recovery silently drops queued `UNDONE` states (false negative)

- **Category:** TLC Soundness Bug (False Negative in Liveness + Checkpoint Recovery)

## Summary

When `ModelChecker` checkpoints while discovered states sit in `theStateQueue`, `TableauDiskGraph` only persists flushed `nodeRAF`/`nodePtrRAF` pointers on disk—never the in-memory `UNDONE` `<fp, tidx>` tableau entries in `TableauNodePtrTable` for queued states. Upon `-recover`, `nodePtrTbl` is rebuilt solely from `nodePtrRAF`, erasing queued states' tableau entries. When those states are later dequeued, `TableauLiveChecker.addNextState` adds an empty header and executes 0 tableau iterations, dropping their outgoing and stuttering behavior-graph edges and missing liveness violations (`exit 0`).

## Reproduction

```bash
# 1. Fresh run detects the violation (x=0 -> x=2 -> stuttering, exits 13):
tlc -workers 1 -fp 0 -seed 1 -cleanup -noGenerateSpecTE LiveRecover.tla

# 2. Checkpoint while x=2 is waiting in theStateQueue (kill when "Checkpointing completed" appears):
JAVA_TOOL_OPTIONS="-Dtlc2.TLCGlobals.chkpt=1" tlc -workers 1 -fp 0 -seed 1 -noGenerateSpecTE -metadir chk_meta LiveRecover.tla

# 3. Recover from the checkpoint (exits 0, missing violation!):
CHKDIR=$(find chk_meta -mindepth 1 -maxdepth 1 -type d | head -n 1)
tlc -workers 1 -fp 0 -seed 1 -recover "$CHKDIR" -cleanup -noGenerateSpecTE LiveRecover.tla
```

## Expected vs Actual

- **Expected:** `x = 0` transitions to `x = 2`, which loops (`x' = 2` / stutters) forever and never reaches `x = 99`, violating `Prop == (x = 2) ~> (x = 99)` (expected exit `13`).
- **Actual:** Recovering from a checkpoint taken while `x = 2` is queued examines all states (`4 states generated, 4 distinct states found, 0 states left on queue` or `3 distinct` before `x=99`), yet drops `x = 2`'s tableau transitions and exits **`0`** (`Model checking completed. No error has been found.`).

## Root Cause

1. When successor `s` (`x = 2`) is discovered in `TableauLiveChecker.addNextState` (`tlatools/org.lamport.tlatools/src/tlc2/tool/liveness/LiveCheck.java`:757), `dgraph.recordNode(successor, tnode1.getIndex())` records `<fp(s), tidx, UNDONE>` only in the in-memory `TableauDiskGraph.nodePtrTbl` (`TableauDiskGraph.java`:106-109, `TableauNodePtrTable.java`:111, 162-168); nothing is written to `nodePtrRAF` until `s` itself is dequeued and expanded.
2. `AbstractDiskGraph.beginChkpt()` (`AbstractDiskGraph.java`:520-529, called from `LiveCheck.beginChkpt()` at `LiveCheck.java`:432-436) only flushes `nodeRAF`/`nodePtrRAF` and records file positions; it never checkpoints `nodePtrTbl`'s `UNDONE` entries.
3. On recovery (`ModelChecker.java`:850-856 -> `AbstractDiskGraph.recover()` at lines 539-550 -> `TableauDiskGraph.makeNodePtrTbl()` at `TableauDiskGraph.java`:218-230), `nodePtrTbl` is reconstructed strictly from `nodePtrRAF`, wiping queued states' `<fp, tidx>` pairs.
4. When a recovered worker dequeues `x = 2` and calls `TableauLiveChecker.addNextState` (`LiveCheck.java`:709-725), `dgraph.setDone(fp0)` (`TableauNodePtrTable.java`:312-323) creates a bare 2-int header (`nodes.length == 2`), so the `for (int nidx = 2; nidx < nodes.length; ...)` loop executes **0** times, silently dropping `x = 2`'s edges from the behavior graph.

## Upstream Fix & Rollout Status

- **Status:** Unfixed on upstream `tlaplus/tlaplus` `master` (`5b5eae3b`, 2026-12-13), `v1.8.0` prerelease / `rolling`, `v1.7.4`, and baseline `40a7882d`. Tracked by open issue `#1527` (2026-11-29; no PR yet).
