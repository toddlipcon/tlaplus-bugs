# 29: Cyclic recursive function triggers unbounded `stacker` mmap growth / OOM panic

- **Category:** Internal Crash / Unbounded Memory Exhaustion (unique to `tla-rs`)

## Summary

Evaluating an ill-founded cyclic recursive function `f[n \in 0..1] == f[1 - n]` loops indefinitely across `stacker::maybe_grow` heap-allocated stacks, growing virtual memory without bound until `mmap` fails and panics (or OOMs the host).

## Reproduction

```bash
# Bound virtual memory & wall time so OOM aborts promptly (exit 134):
(ulimit -v 1048576 2>/dev/null || true; timeout 3 tla RecCyclicMin.tla --config RecCyclicMin.cfg)
```

## Expected vs Actual

- **Expected (TLC):** Fails cleanly and immediately (`exit 75`: `Error: This was a Java StackOverflowError.`).
- **Actual (`tla-rs`):** Allocates 8 MiB stack segments via `stacker` until OOM; with `ulimit -v 1048576`, aborts (`exit 134`) with `mmap failed to allocate stack: Cannot allocate memory (os error 12)`.

## Root Cause

`apply_memoized` / `value_at` (`src/eval/recursive.rs`:235-281) has no active-key cycle check or recursion depth limit, while `eval` (`src/eval/core.rs`:27-32) calls `stacker::maybe_grow(512 KiB, 8 MiB, ...)` on each recursive step.
