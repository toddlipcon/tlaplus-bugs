# 01: `Tool.java` `OPCODE_fa` ignores `FcnLambdaValue.excepts` in `Init`, `Next`, and `ENABLED`

- **Category:** TLC Soundness Bug (False Negative in `Next`; Wrong State Space / False Positive in `Init` and `ENABLED`)

## Summary

Applying a function literal modified with `EXCEPT` inside `Next`, `Init`, or `ENABLED` silently drops all `EXCEPT` updates and evaluates the original un-updated function body instead.

## Reproduction

```bash
tlc -cleanup -noGenerateSpecTE Bug1Next.tla
tlc -cleanup -noGenerateSpecTE Bug1Init.tla
tlc -cleanup -noGenerateSpecTE Bug1Enabled.tla
```

## Expected vs Actual

- **`Bug1Next.tla` (False Negative):** `[[i \in {1} |-> FALSE] EXCEPT ![1] = TRUE][1]` equals `TRUE`, so `x' = 1` is enabled and violates `Inv == x = 0` (expected exit `12`). TLC instead drops the `EXCEPT`, evaluates the body `FALSE`, drops the transition, and exits **`0`** (`Model checking completed. No error has been found.`, 1 distinct state).
- **`Bug1Init.tla` (False Initial State):** `[[i \in Nat |-> TRUE] EXCEPT ![1] = FALSE][1]` equals `FALSE`, so there are 0 initial states and `Inv == x # 0` holds vacuously (expected exit `0`). TLC ignores the `EXCEPT`, generates `x = 0`, and exits **`12`** (`Invariant Inv is violated`).
- **`Bug1Enabled.tla` (False `ENABLED`):** `[[i \in {1} |-> TRUE] EXCEPT ![1] = FALSE][1]` is `FALSE`, so `ENABLED (...)` is `FALSE` and `Inv` holds (expected exit `0`). TLC ignores the `EXCEPT` and exits **`12`**.

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/impl/Tool.java`:
- `getInitStatesAppl` (lines 727-738)
- `getNextStatesApplSwitch` (lines 1263-1273)
- `enabledApplImpl` (lines 3230-3242)

All three `OPCODE_fa` handlers check `if (fval instanceof FcnLambdaValue)` and `if (fcn.fcnRcd == null)` without checking `fcn.excepts == null` (`tlatools/org.lamport.tlatools/src/tlc2/value/impl/FcnLambdaValue.java`:36, 400-416). In `Next` and `ENABLED` (lines 1265 and 3232), `EvalControl.KeepLazy` is passed, keeping finite functions as `FcnLambdaValue` with `fcnRcd == null`, so TLC dispatches straight to `fcn.body` and drops `fcn.excepts`.

## Upstream Fix & Rollout Status

- **Status:** **FIXED on upstream `master`** (verified empirically on `5b5eae3b`, 2026-12-13: all 3 cases fixed — `Bug1Next` exits `12`, `Bug1Init` exits `0`, `Bug1Enabled` exits `0`).
- **Commit / PR / Issue:** `tlaplus/tlaplus` commit `5073dc59fc5b` (*"Honor lazy-function EXCEPT in TLC state generation and liveness (#1518)"*, merged 2026-12-03, fixes `#1515`).
- **Rollout:**
  - **GitHub `v1.8.0` prerelease / `rolling` / daily tags `>= 2026.12.03.193208`:** **Rolled out** (verified on `2026-12-13` `tla2tools.jar`, `X-Git-Revision: 5b5eae3bba8d`).
  - **Latest non-prerelease GitHub release (`v1.7.4`, 2024-08-05):** **Not rolled out** (still reproduces).
  - **Pinned baseline (`40a7882d`, 2026-12-01):** **Reproduces** (18 commits behind `master`; independently rediscovered 3× organically by FuzzTLA differential fuzzing in both over- and under-approximation directions).
