# 32: `TableauLiveChecker.addNextState` drops fair action edges under bisimilar `VIEW` or `SYMMETRY`

- **Category:** TLC Liveness Soundness Bug (False Negative `exit 0` under `VIEW` and `SYMMETRY`)

## Summary

When a transition reaches a distinct concrete state whose `VIEW` projection (or `SYMMETRY` canonical representative) matches an already-explored state `fp0` at a tableau node `t_stay`, `LiveCheck$TableauLiveChecker.addNextState` inserts a stuttering self-loop `(fp0, t_stay) -> (fp0, t_stay)` with action fairness bit `<<Flip>>_vars = FALSE` first, and then drops the genuine fair transition `(fp0, t_stay) -> (fp0, t_stay)` with `<<Flip>>_vars = TRUE` because `GraphNode.transExists(fp0, t_stay)` ignores action fairness bits. Even when `VIEW V == x` is a 100% bisimilar abstraction (and with zero TLC warnings), TLC misses the accepting fair cycle and exits `0`.

## Reproduction

```bash
# Soundness failure with bisimilar VIEW V == x (exits 0 instead of 13):
tlc -cleanup -noGenerateSpecTE BisimViewLiveness.tla

# Baseline without VIEW (correctly detects violation, exit 13):
tlc -cleanup -noGenerateSpecTE -config BisimViewLiveness_NoView.cfg BisimViewLiveness.tla

# Same bug triggered via SYMMETRY Permutations(S) (exits 0 instead of 13):
tlc -cleanup -noGenerateSpecTE M.tla
```

## Expected vs Actual

- **Expected:** After `Go1` (`x = 0 -> x = 1`) and `Back0` (`x = 1 -> x = 0`), the fair cycle `(x = 0, y = 0) <-> (x = 0, y = 1)` via `Flip` satisfies `WF_vars(Flip)` and violates `Prop == (<>(x = 1)) => []<>(x = 1)` (exit `13`).
- **Actual:** With `VIEW V` (`BisimViewLiveness.cfg`) or `SYMMETRY Sym` (`M.cfg`), TLC drops the `<<Flip>>_vars` edge in the behavior graph and exits **`0`** (`Model checking completed. No error has been found.`).

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/liveness/LiveCheck.java`:758-760 and `880-970`, plus `tlatools/org.lamport.tlatools/src/tlc2/tool/liveness/GraphNode.java`:241-268 (`transExists`):
- When `ptr1 == -1` and `isDone(fp0)` holds (different concrete state mapping to the same `VIEW`/`SYMMETRY` fingerprint `fp0`), TLC calls `addNextState(tool, s1, fp0, t_stay, ...)` (`LiveCheck.java`:758-760).
- `addNextState` inserts the stuttering transition `(fp0, t_stay) -> (fp0, t_stay)` with all action bits cleared (`lines 895-936`), then checks `if (!node.transExists(fp1, t_stay))` (`lines 942-969`) before adding `(fp0, t_stay) -> (fp0, t_stay)` for `Flip`. Because `GraphNode.transExists` compares only `(fp, tidx)` and ignores action fairness bits, the fair `Flip` edge is discarded.
