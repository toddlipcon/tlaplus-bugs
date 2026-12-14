# 48: `%` accepts non-positive divisors (`x % -1 = 0`) instead of raising a domain error

- **Category:** Wrong Evaluation / Silent Acceptance of Undefined Arithmetic (unique to `tla-rs`)
- **Discovered by:** FuzzTLA differential fuzzing campaign

## Summary

In TLA+ `Integers`, `a % b` is defined only for positive divisors `b > 0` (TLC raises error code `2169`: *"The second argument of % should be a positive number"*). `tla-rs` (`v0.24.11` and released `v0.24.12`) only rejects `b = 0`, silently evaluating `(-1) % (-1)` to `0`. In `Bug2Guard.tla`, this lets an invalid guard pass silently (`exit 0`, exploring 2 states); in `Bug2NegMod.tla`, it takes a spurious `x = -1 -> x = 0` transition before failing on `0 % 0` (`division by zero`).

## Reproduction

```bash
# Silently accepts (-1) % (-1) = 0 and exits 0 (2 states):
tla Bug2Guard.tla --config Bug2Guard.cfg

# Takes spurious x = -1 -> x = 0 transition, then errors on 0 % 0:
tla Bug2NegMod.tla --config Bug2NegMod.cfg
```

## Expected vs Actual

- **Expected (TLC):** Both specs fail immediately at state `x = -1` with TLC error `2169` (`The second argument of % should be a positive number, but instead it is: -1`).
- **Actual (`tla-rs` `v0.24.11` & released `v0.24.12`):**
  - `Bug2Guard.tla`: exits **`0`** (`Model checking complete. No errors found.`, 2 states).
  - `Bug2NegMod.tla`: transitions to `x = 0` and fails with `error: division by zero` on state 1 instead of rejecting `b = -1` on state 0.

## Root Cause

In `src/eval/core.rs` (`Expr::Mod`, around line 658): the evaluator only checked `b == 0` instead of `b <= 0` before computing the remainder.

## Upstream Fix & Rollout Status

- **Released `v0.24.12` (crates.io `tla-checker` / GitHub Releases, `4bc7c52f`, 2026-12-09):** **Not rolled out** (still reproduces).
- **Upstream `main` (`c58cb4fb`, `0.24.13`, UNRELEASED):** **FIXED** by commit `0498b20` (*"raise TLC's errors for a nonpositive % divisor and an unset TLCGet index (#283)"*, merged 2026-12-11, fixes `#189`). Verified empirically: both `Bug2Guard` and `Bug2NegMod` now report `error: The second argument of % should be a positive number, but instead it is: -1`. **Not yet published in any release.**
- **Local fuzzing fork:** Fixed in commit `a0245f9`.
