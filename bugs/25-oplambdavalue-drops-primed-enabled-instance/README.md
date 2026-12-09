# 25: `OpLambdaValue.eval` drops `EvalControl.Primed`, breaking `Context.branch` cutoff in `ENABLED` + `INSTANCE`

- **Category:** TLC Soundness Bug (False Negative `exit 0` on violated `INVARIANT` & Runtime Crash `exit 75`)

## Summary

Inside `ENABLED`, TLC inserts a `Context.branch(c)` barrier so primed variable lookups stop at `TLCStateFun`. When a `LAMBDA` expression appears inside a primed expression `(SelectSeq(<<1, 2>>, LAMBDA a : a = x))'` (or `<<A>>_(SelectSeq(...))` / `UNCHANGED SelectSeq(...)`), `OpLambdaValue` captures `this.control` with `EvalControl.Primed` set. However, `OpLambdaValue.eval` only preserves `EvalControl.Enabled` and drops `EvalControl.Primed`. Inside the `LAMBDA` body, `cutoff` becomes `false`, causing `Context.lookup` to walk past the `Context.branch` barrier into outer `INSTANCE WITH` substitutions (`x <- y` or `v2 <- v + 10`), producing a silent false negative (`exit 0`, even with `LazyValue.off=true`) or crashing with `exit 75`.

## Reproduction

```bash
# False negative (exits 0 instead of 12, even with LazyValue.off=true):
tlc -cleanup -noGenerateSpecTE OuterSwap61.tla
JAVA_TOOL_OPTIONS="-Dtlc2.value.impl.LazyValue.off=true" tlc -cleanup -noGenerateSpecTE OuterSwap61.tla

# Baseline pure-TLA+ SelectSeq without Java override (violates Inv as expected, exits 12):
tlc -cleanup -noGenerateSpecTE -config SwapPure.cfg OuterSwap61.tla

# Single-file variant with outer substitution v2 <- v + 10 (crashes exit 75):
tlc -cleanup -noGenerateSpecTE SinglePrimeLamFN.tla
```

## Expected vs Actual

- **`OuterSwap61.tla` (`Next`):** Under `I == INSTANCE InnerSwap61 WITH x <- y, y <- x`, `I!Op` evaluates `ENABLED (y' = 1 /\ x' = 2 /\ SelectSeq(<<1, 2>>, LAMBDA a : a = y') = <<1>>)`, which is `TRUE` (`z' = 1` violates `Inv == z = 0`, expected exit `12`, matching `SwapPure.cfg`). Instead, `LAMBDA`'s `x` walks past the `Context.branch` cutoff, picks up `x <- y` (`y' = 2`), computes `<<2>> # <<1>>`, evaluates `I!Op` to `FALSE`, and exits **`0`** (`Model checking completed. No error has been found.`).
- **`SinglePrimeLamFN.tla`:** Exits **`75`** (`In evaluation, the identifier v is either undefined or not an operator.`) instead of `12`.

## Root Cause

1. Inside `OPCODE_enabled` (`tlatools/org.lamport.tlatools/src/tlc2/tool/impl/Tool.java`:2578-2584), `Context.branch(c)` (line 2581) pushes a `null`-name barrier (`Context.lookup` at `tlc2/util/Context.java`:123-139 stops when `cur.name == null && cutoff == true`).
2. `OPCODE_prime` (`Tool.java`:2736), `<<A>>_e` (`line 3064`), and `UNCHANGED e` (`line 3596`) set `EvalControl.Primed`, which `evalImplOpArgKind` (`Tool.java`:1888-1895) stores in `OpLambdaValue.control`.
3. When `Sequences.SelectSeq` invokes `OpLambdaValue.eval(args, EvalControl.Clear)`, `tlatools/org.lamport.tlatools/src/tlc2/value/impl/OpLambdaValue.java`:130-131 restores only `EvalControl.Enabled` (`EvalControl.isEnabled(this.control) ? EvalControl.setEnabled(control) : control`), dropping `EvalControl.Primed`.
4. Inside the `LAMBDA` body, `Tool.evalApplImpl` (`Tool.java`:1916) passes `EvalControl.isPrimed(control)` (`false`) as `cutoff` to `lookup`, leaking outer `INSTANCE WITH` substitutions.
