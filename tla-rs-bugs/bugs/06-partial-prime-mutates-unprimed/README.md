# 06: `walk`/`inference` silently preserve unprimed elements on under-specified `Next == f'[1] = 99`

- **Category:** Soundness Bug (False Negative / Unsound Under-Specified Priming; unique to `tla-rs`)

## Summary

In TLA+, `Next == f'[1] = 99` only constrains component `1` of `f'` (`f'` itself is unassigned/under-specified, and `f' = <<99, 0>>` also satisfies `Next`). Without `--allow-unassigned-stutter`, `tla-rs` falls back to reading unprimed `f`, silently mutates `<<10, 20>>` into `<<99, 20>>`, and reports `Inv == f[2] = 20` as holding (`exit 0`).

## Reproduction

```bash
tla PartialPrimeMin.tla --config PartialPrimeMin.cfg
TLA_ENGINE=inference tla PartialPrimeMin.tla --config PartialPrimeMin.cfg
```

## Expected vs Actual

- **Expected (TLC):** Exits **`75`** (`In evaluation, the identifier f is either undefined or not an operator.` on line 4); `tla-rs`'s own `src/eval/walk.rs`:843 documents that `f'` must already be assigned.
- **Actual (`tla-rs`):** Both default `walk` and `TLA_ENGINE=inference` generate `f = <<99, 20>>` and exit **`0`** (`Model checking complete. No errors found.`, `Reachable states: 2`).

## Root Cause

In `src/eval/walk.rs`:839-847 (`assign_or_constrain`), when `f'` (`key`) is not yet in `env`, line 839 runs `env.get(&key).cloned().or_else(|| env.get(name).cloned())`, falling back to unprimed `f` and updating `<<10, 20>>` to `<<99, 20>>`. The `inference` engine has the same fallback in `src/eval/candidates.rs`:105, 196.
