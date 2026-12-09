# 12: SANY higher-order level checking bypassed when operator parameter is wrapped in `LAMBDA` or `LET`

- **Category:** SANY Level-Check Unsoundness (accepts `(x')'`, `UNCHANGED (x')`, and `[ [](x = 0) ]_x`, causing TLC runtime crashes)

## Summary

Passing a formal operator parameter `F(_)` inside a `LAMBDA a : F(a)` or `LET G(a) == F(a)` wrapper to another higher-order operator (`K1(G(_)) == G(x')` or `K2(G(_), z) == G(z)`) drops the argument level constraint on `F`. SANY accepts all of `P1..P9` with 0 semantic/level errors, and `tlc` proceeds past SANY only to crash at runtime (`exit 75` or `exit 255`).

## Reproduction

```bash
# Both fail at TLC runtime instead of SANY semantic/level checking (expected exit 150):
tlc -cleanup -noGenerateSpecTE TestSanyHO.tla
tlc -cleanup -noGenerateSpecTE -config TestSanyHO_P9.cfg TestSanyHO.tla

# Optional standalone SANY check (wrongly exits 0 with 0 errors):
tla2sany -error-codes TestSanyHO.tla
```

## Expected vs Actual

- **Expected:** Expanding `P1..P8` produces `(x')' = x'` or `UNCHANGED (x')` (level 2 inside `'` / `UNCHANGED`, max allowed 1), and `P9` produces `[]<>([ [](x = 0) ]_x)` (level 3 inside `[]_x`, max allowed 2). SANY should reject all of `P1..P9` with a level error (`tlc` exit `150`, `tla2sany -error-codes` exit `4`).
- **Actual:** SANY exits `0` with 0 errors. `tlc TestSanyHO.tla` passes SANY and crashes at evaluation (`exit 75`: `In evaluation, the identifier x is either undefined or not an operator`); `tlc -config TestSanyHO_P9.cfg TestSanyHO.tla` passes SANY and crashes in liveness (`exit 255`: `TLC encountered a temporal formula ([]A) when evaluating a predicate or action`).

## Root Cause

1. Inside `LAMBDA a : F(a)` and `LET G(a) == F(a)`, `OpApplNode.levelCheck` (`tlatools/org.lamport.tlatools/src/tla2sany/semantic/OpApplNode.java`:986, 1008) records `ArgLevelParam(F, 0, a)`, and `OpDefNode.levelCheck` (`OpDefNode.java`:1169-1176) retains it in `G.argLevelParams` (since `!F.occur(params)`), while `G.getMaxLevel(0)` remains `MaxLevel (3)` (`OpDefNode.java`:1079-1089).
2. At `K1(G)` / `K2(G, z)`, `OpApplNode.levelCheck` (`OpApplNode.java`:540-587, 820-842, 920-938) only propagates `minMaxLevel` and `opLevelCond` when `opd.getOp().isParam()` (`FormalParamNode`), ignoring `opdDef.getArgLevelParams()` on compound `OpDefNode` wrappers (`LAMBDA` / `LET`).
