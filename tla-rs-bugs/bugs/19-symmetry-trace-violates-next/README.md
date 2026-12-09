# 19: Counterexample trace under `SYMMETRY` prints canonical states violating `Next`

- **Category:** Counterexample Trace Corruption under `SYMMETRY` (unique to `tla-rs`)

## Summary

Under `SYMMETRY`, BFS stores canonicalized representative states in `states`, and `reconstruct_trace` prints those canonical representatives directly without inverting the symmetry permutation applied at each transition. In `SymTraceMin`, the printed counterexample keeps `(x = m1, y = m2)` unchanged from `State 0` to `State 1`, violating `Next`'s `x' = y /\ y' = x`.

## Reproduction

```bash
tla SymTraceMin.tla --config SymTraceMin.cfg --allow-deadlock
```

## Expected vs Actual

- **Expected (TLC):** Prints a valid trace satisfying `Next`: `(x = m2, y = m1, pc = 0) -> (x = m1, y = m2, pc = 1) -> (x = m1, y = m2, pc = 2)`.
- **Actual (`tla-rs`):** Exits `1` (`Invariant 0 (Inv) violated!`), printing an invalid transition where `x, y` do not swap:
  `State 0: (x = m1, y = m2, pc = 0) -> State 1: (x = m1, y = m2, pc = 1) -> State 2: (x = m1, y = m2, pc = 2)`.

## Root Cause

BFS canonicalizes states via `symmetry.canonicalize` (`src/checker.rs`:1217, 1684) before storing them in `states`, and `reconstruct_trace` (`src/checker.rs`:1233-1252, called at 1409, 1418, 1488, 1519) follows `parent` pointers without recording or inverting the canonicalizing permutation per step.
