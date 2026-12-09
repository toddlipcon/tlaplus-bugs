# 08: Unnamed `INSTANCE WITH` performs capture-prone substitution over operator parameters (`exit 0` false negative)

- **Category:** Soundness Bug (False Negative via Variable Capture; unique to `tla-rs`)

## Summary

In `INSTANCE ModCap WITH c <- y`, `ModCap!Op(y) == c # y` has formal parameter `y`, while `c` is instantiated with outer variable `y`. `tla-rs` substitutes `c -> y` directly into `Op`'s body without alpha-renaming `Op`'s parameter `y`, turning `Op(y)` into `y # y` (`FALSE`), dropping the `z' = 1` transition, and silently exiting `0` on violated `Inv`.

## Reproduction

```bash
tla UnnamedInstCapture.tla --config UnnamedInstCapture.cfg
```

## Expected vs Actual

- **Expected (TLC):** `Op(2)` evaluates `1 # 2 = TRUE`, reaches `z = 1`, and violates `Inv == z = 0` (`exit 12`).
- **Actual (`tla-rs`):** Evaluates `Op(2)` as `2 # 2 = FALSE`, explores only 1 state, and exits **`0`** (`Model checking complete. No errors found.`).

## Root Cause

In `src/modules.rs`:795-814 (`substitute_definitions`), line 810 calls `substitute_expr(body, &free)` directly without alpha-renaming colliding operator parameters `params` (unlike capture-avoiding `substitute_operator` in `src/substitution.rs`:54-82).
