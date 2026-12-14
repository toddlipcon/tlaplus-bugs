# 40: `Tool.getNextStates` does not short-circuit `\/` inside pure state/constant predicates called in `Next`

- **Category:** Evaluation Bug (Spurious Runtime Error `exit 75` in `Next` vs Passing `exit 0` in `Inv`)
- **Discovered by:** FuzzTLA metamorphic fuzzing campaign (`RecursionTLC!SetAllPositive`)

## Summary

In `Tool.evalAppl` (used for invariants and expressions), `OPCODE_lor` short-circuits `TRUE \/ rhs` without evaluating `rhs`. However, in `Tool.getNextStatesApplSwitch`, `OPCODE_lor` unconditionally evaluates every disjunct to collect nondeterministic successor states—even when invoked inside a pure constant/state-level predicate (no primed variables) such as a recursive base case `AllPos(S) == S = {} \/ (LET e == CHOOSE y \in S : TRUE IN ...)`. Calling `AllPos({1})` in `Inv` passes (`exit 0`), whereas calling the exact same `AllPos({1})` as a guard in `Next` evaluates the dead `CHOOSE y \in {} : TRUE` branch and crashes (`exit 75`).

## Reproduction

```bash
# Crashes TLC with exit 75 ("CHOOSE x \in S: P, but no element of S satisfied P"):
tlc -cleanup -noGenerateSpecTE TlcRecDisjNoShortCircuit.tla

# Control calling the exact same AllPos({1}) in Inv passes (exit 0):
tlc -cleanup -noGenerateSpecTE TlcRecDisjInInv.tla
```

## Expected vs Actual

- **`TlcRecDisjNoShortCircuit.tla`:** `AllPos({1})` reduces to `AllPos({})`, where `S = {}` is `TRUE` and the disjunction holds without evaluating `CHOOSE y \in {} : TRUE` (expected exit `0`, 3 distinct states). TLC instead evaluates the second disjunct and crashes with exit **`75`** (`Attempted to compute the value of an expression of form CHOOSE x \in S: P, but no element of S satisfied P`).
- **`TlcRecDisjInInv.tla` (control):** Evaluating `AllPos({1})` in `Inv` takes `Tool.evalAppl` (`OPCODE_lor`), short-circuits on `S = {}`, and exits **`0`** (`Model checking completed. No error has been found.`).

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/impl/Tool.java`:
- `getNextStatesApplSwitch` (`OPCODE_lor`, lines 1198-1219) iterates `for (int i = 0; i < alen; i++)` over all disjuncts without checking whether the disjunction has level `<= StateLevel` (no primed variables) and could be evaluated via short-circuiting `evalAppl` (`Tool.java`:2608-2615).

## Upstream Fix & Rollout Status

- **Status:** Unfixed on upstream `tlaplus/tlaplus` `master` (`5b5eae3b`, 2026-12-13), `v1.8.0` prerelease / `rolling`, `v1.7.4`, and baseline `40a7882d`. See related upstream discussion in issue `#1168`.
