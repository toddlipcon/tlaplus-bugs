# 02: `LazyValue` caching unsound across `TLCStateFun` bindings not in `TLCState.vars` (`ENABLED` + `INSTANCE`)

- **Category:** TLC Soundness Bug (False Negative in `Bug2FN`; False Positive in `Bug2Min`)

## Summary

Inside `ENABLED` over an instantiated module (`INSTANCE M WITH v <- x`), `LazyValue` caches `LET`-bound action expressions keyed by `TLCState.isSubset`, which only inspects root `TLCState.vars` (`[x]`) and ignores `TLCStateFun` bindings for `M`'s variable `v`. Consequently, a cached value from the first disjunct (`v' = 1`) is erroneously reused in the second disjunct (`v' = 2`), flipping `I!Op` from `TRUE` to `FALSE`.

## Reproduction

```bash
tlc -cleanup -noGenerateSpecTE Bug2FN.tla
tlc -cleanup -noGenerateSpecTE Bug2Min.tla
# Workaround (disables LazyValue cache):
JAVA_TOOL_OPTIONS="-Dtlc2.value.impl.LazyValue.off=true" tlc -cleanup -noGenerateSpecTE Bug2FN.tla
```

## Expected vs Actual

Under `I == INSTANCE M WITH v <- x`, `I!Op` expands to `ENABLED (LET z == x' = 1 IN (x' = 1 /\ ~z) \/ (x' = 2 /\ ~z))`. Setting `x' = 2` makes `z` equal `FALSE` and `~z` equal `TRUE`, so `I!Op` is identically `TRUE`.

- **`Bug2FN.tla` (`Inv == ~I!Op`, False Negative):** `Inv` is identically `FALSE` (expected exit `12`). TLC evaluates `I!Op` to `FALSE`, so `Inv` evaluates to `TRUE` and TLC exits **`0`** (`Model checking completed. No error has been found.`).
- **`Bug2Min.tla` (`Inv == I!Op`, False Positive):** `Inv` holds (expected exit `0`), yet TLC exits **`12`** (`Invariant Inv is violated by the initial state`).
- With `JAVA_TOOL_OPTIONS="-Dtlc2.value.impl.LazyValue.off=true"`, `Bug2FN.tla` exits `12` and `Bug2Min.tla` exits `0` as expected.

## Root Cause

1. `Tool.evalApplImpl` (`tlatools/org.lamport.tlatools/src/tlc2/tool/impl/Tool.java`:2580-2582) enters `ENABLED` with `TLCStateFun.Empty` and `Context.branch(c)`.
2. `Tool.enabledApplImpl` (`Tool.java`:3332) calls `getPrimedVar(v', c, true)` -> `c.lookup(v, true)`, which stops at the `Context.branch` cutoff, so `s1` (`TLCStateFun`) binds `M`'s `v` (not in root `TLCState.vars = [x]`) directly (`Tool.java`:3346, `TLCStateFun.java`:47-49).
3. Evaluating `~z` in disjunct 1 (`v' = 1`) caches `z = TRUE` under `cache.s1 = TLCStateFun([v |-> 1])` (`tlatools/org.lamport.tlatools/src/tlc2/value/impl/LazyValue.java`:191-204).
4. In disjunct 2 (`v' = 2`), `LazyValue.getCachedValue` (`LazyValue.java`:169-170) checks `TLCState.isSubset(s1, cache.s1)` (`tlatools/org.lamport.tlatools/src/tlc2/tool/TLCState.java`:275-284), which iterates only over `TLCState.vars` (`[x]`), ignores `v` in `TLCStateFun`, returns `PartialBoolean.YES`, and reuses the stale `TRUE` cached for `v' = 1`.
