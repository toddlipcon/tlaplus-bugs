# 49: Safety-only BFS expands `Next` on Init state 0 before checking `Inv` on all initial states

- **Category:** Wrong Evaluation / Spurious Crash Masking Initial-State Invariant Violation (unique to `tla-rs`)
- **Discovered by:** FuzzTLA differential fuzzing campaign

## Summary

TLC checks `INVARIANT` on every generated initial state before expanding `Next` on any initial state. In `tla-rs` (`v0.24.11` and released `v0.24.12`), safety-only BFS checks `Inv` only when a state is popped from the BFS queue and immediately expands `Next` on that state. Consequently, when initial state `x = FALSE` is popped first (passing `Inv == ~x`), `tla-rs` evaluates `Next` on `x = FALSE` and crashes on `CASE FALSE -> {1}` (`error: no case matched`) instead of reporting the immediate initial-state `Inv` violation on `x = TRUE`.

## Reproduction

```bash
tla Bug6InitInvBeforeNext.tla --config Bug6InitInvBeforeNext.cfg
```

## Expected vs Actual

- **Expected (TLC):** Checks `Inv == ~x` across both initial states (`x = FALSE`, `x = TRUE`) before calling `Next`, immediately reporting `Invariant Inv is violated` on `x = TRUE` (exit `12`).
- **Actual (`tla-rs` `v0.24.11` & released `v0.24.12`):** Pops `x = FALSE`, passes `Inv`, expands `Next`, and crashes with `error: no case matched` (`exit 1`) before ever checking `Inv` on initial state `x = TRUE`.

## Root Cause

In `src/checker.rs` (`check_with_state_vars`, around lines 1088-1260): initial states were pushed onto the BFS queue without checking invariants upon generation; invariants were checked lazily on dequeue immediately before generating successors via `Next`.

## Upstream Fix & Rollout Status

- **Released `v0.24.12` (crates.io `tla-checker` / GitHub Releases, `4bc7c52f`, 2026-12-09):** **Not rolled out** (still reproduces).
- **Upstream `main` (`c58cb4fb`, `0.24.13`, UNRELEASED):** **FIXED** by commit `744a10a` (*"check each state's invariants when it is generated, as TLC does (#449)"*, merged 2026-12-10, fixes `#265`). Verified empirically: `Bug6InitInvBeforeNext` now reports `Invariant 0 (Inv) violated!` at state 0 (`x = TRUE`). **Not yet published in any release.**
- **Local fuzzing fork:** Fixed in commits `2af8775` + `cc111ef`.
