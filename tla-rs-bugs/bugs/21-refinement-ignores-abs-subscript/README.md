# 21: `--check-refinement` ignores `Abs!Spec`'s `[][Next]_v` subscript, falsely rejecting valid stuttering steps

- **Category:** Refinement False Positive / Unsound Stutter Check (unique to `tla-rs`)

## Summary

`AbsSub!Spec` is `Init /\ [][Next]_a`, meaning a concrete step that leaves `a` (`x`) unchanged satisfies `[A!Next]_x` even if `b` (`y`) changes. However, `tla-rs --check-refinement` ignores the subscript `a` and requires *every* declared abstract variable (`a` and `b`) to be unchanged for a transition to count as stuttering, rejecting valid refinements.

## Reproduction

```bash
tla ConcSub.tla --config ConcSub.cfg --check-refinement A
```

## Expected vs Actual

- **Expected (TLC checking `PROPERTY RefProp`):** Exits **`0`** (`Model checking completed. No error has been found.`, `2 distinct states`).
- **Actual (`tla-rs`):** Exits **`1`** (`Refinement violated: a transition is neither a A!Next step nor a stutter` on `State 0 (x=0, y=0) -> State 1 (x=0, y=99)`).

## Root Cause

`RefinementSpec::resolve` and `step_refines` (`src/refinement.rs`:80-213, lines 102-119, 200-211) ignore `Abs!Spec`'s `[][Next]_v` subscript (`a`) and require all declared abstract variables (`a` and `b`) to remain equal for a step to be accepted as stuttering.
