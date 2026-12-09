# 30: `SimulationWorker` reports false-positive `Deadlock reached` when `CONSTRAINT` or `ACTION_CONSTRAINT` prunes all successors

- **Category:** TLC Soundness Bug (Simulation False Positive: `tlc -simulate` exits `11` on deadlock-free specs)

## Summary

In simulation mode (`tlc -simulate`), `SimulationWorker.addElement` filters candidate next states against `tool.isInModel(t)` (`CONSTRAINT`) and `tool.isInActions(s, t)` (`ACTION_CONSTRAINT`) *before* adding them to `nextStates`. Whenever a constraint prunes all outgoing transitions of a non-deadlocked state (`x = 1 -> x' = 2`), `nextStates` is empty and `simulateRandomTrace` falsely reports `Error: Deadlock reached.` (`exit 11`), whereas BFS and DFID stop exploring at the constraint boundary and exit `0`.

## Reproduction

```bash
# BFS & DFID pass (exit 0) for both CONSTRAINT and ACTION_CONSTRAINT:
tlc -cleanup -noGenerateSpecTE ConstrNoExt.tla
tlc -dfid 10 -cleanup -noGenerateSpecTE ConstrNoExt.tla
tlc -cleanup -noGenerateSpecTE -config ActConstrDeadlockMin.cfg ConstrNoExt.tla

# Simulation falsely reports Deadlock reached (exit 11!):
tlc -simulate num=5 -seed 1 -cleanup -noGenerateSpecTE ConstrNoExt.tla
tlc -simulate num=5 -seed 1 -cleanup -noGenerateSpecTE -config ActConstrDeadlockMin.cfg ConstrNoExt.tla
```

## Expected vs Actual

- **Expected:** Every reachable state (`x \in {0, 1, 2}`) has an enabled `Next` transition, so the specification is deadlock-free; `CONSTRAINT` and `ACTION_CONSTRAINT` only bound state-space exploration. `tlc -simulate` should stop extending the trace at the constraint boundary and exit `0` like BFS and DFID.
- **Actual:** `tlc -simulate num=5 -seed 1` exits **`11`** (`Error: Deadlock reached.`, trace `State 1: x = 0 -> State 2: x = 1`) for both `CONSTRAINT` and `ACTION_CONSTRAINT`.

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/SimulationWorker.java`:
- `addElement` (lines 616-619) tests `if (tool.isInModel(t) && tool.isInActions(s, t))` before adding `t` to `nextStates`. When all enabled transitions from `x = 1` are pruned by a constraint, `nextStates` remains empty and `simulateRandomTrace` (lines 692-696) reports `EC.TLC_DEADLOCK_REACHED`.
- By contrast, BFS (`Worker.java`:125-129, 420-435) and DFID (`DFIDModelChecker.java`:396, 425) check deadlock (`sz == 0`) *before* `isInModel`/`isInActions` filtering.
