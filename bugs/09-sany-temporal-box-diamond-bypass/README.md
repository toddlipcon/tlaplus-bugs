# 09: SANY `[]` / `<>` action-level check bypassed by `LET` and `LABEL`

- **Category:** SANY Level-Check Unsoundness (and TLC accepts `[]<>(LET ...)` silently)

## Summary

In TLA+, `[]A` and `<>A` forbid arbitrary action-level `A` unless `A` is `[B]_v` (for `[]`) or `<<B>>_v` (for `<>`), because formulas like `[](x' = 1)` or `[]<>(x' = x)` are stuttering-sensitive. SANY rejects `[](x' = 1)` and `[]<>(x' = x)` directly, yet silently accepts them when wrapped in `LET ... IN` or a label `L :: ...`. Moreover, `tlc` silently checks `P5 == []<>(LET y == 0 IN x' = x)` and exits `0`.

## Reproduction

```bash
# Both SANY (via tlc) and TLC model checking pass silently (exit 0) instead of failing SANY level checking (exit 150):
tlc -cleanup -noGenerateSpecTE SanyTemp.tla

# Optional standalone SANY check (also exits 0 with 0 errors):
tla2sany -error-codes SanyTemp.tla
```

## Expected vs Actual

- **Expected:** `P1`..`P3` and `P5` are stuttering-sensitive temporal formulas (`[](LET ...)` / `<>(LET ...)` / `[](L :: ...)` / `[]<>(LET ...)`), so SANY must reject them with a level error (`tlc` exit `150`, `tla2sany -error-codes` exit `4`), just as it rejects `[](x' = 1)` and `[]<>(x' = x)`. (Note `P4 == Op(x' = 1)` is a known limitation documented in `LevelNode.java`:403-430.)
- **Actual:** SANY exits `0` with 0 semantic/level errors, and `tlc` checks `PROPERTY P5` and exits **`0`** (`Model checking completed. No error has been found.`).

## Root Cause

In `tlatools/org.lamport.tlatools/src/tla2sany/semantic/OpApplNode.java`:1041-1072, the `[]` and `<>` level check requires `(arg.getLevel() == ActionLevel) && (arg.getKind() == OpApplKind)` before checking `"$SquareAct"` / `"$AngleAct"`. Wrapping an action in `LET ... IN` (`LetInKind`) or a label `L :: ...` (`LabelKind`) keeps `arg.getLevel() == ActionLevel` while making `arg.getKind() != OpApplKind`, skipping the check entirely. (`BuiltInOperators.java`:107-108 also sets `ArgMaxLevels` of `[]` and `<>` to `3`.)

## Upstream Fix & Rollout Status

- **Status:** Unfixed on upstream `tlaplus/tlaplus` `master` (`5b5eae3b`, 2026-12-13), `v1.8.0` prerelease / `rolling`, `v1.7.4`, and baseline `40a7882d`. Related open issue `#1160` (2025-03-15; no PR yet).
