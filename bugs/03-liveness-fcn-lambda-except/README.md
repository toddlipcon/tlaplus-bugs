# 03: `Liveness.java` `OPCODE_fa` ignores `FcnLambdaValue.excepts` and discards `getFcnContext()`

- **Category:** TLC Soundness Bug (Liveness False Negative, False Positive, and Runtime Error)

## Summary

During temporal formula translation in `Liveness.astToLive`, function application (`OPCODE_fa`) on a lazy `FcnLambdaValue` (e.g., domain `Nat`) drops any `EXCEPT` updates and discards the `Context` returned by `tool.getFcnContext`, causing false negatives (`exit 0` on violated temporal properties), false positives (`exit 13` on valid properties), and spurious undefined-identifier crashes (`exit 151`).

## Reproduction

```bash
# False negative (violated ~> property, exits 0):
tlc -cleanup -noGenerateSpecTE Min16LeadsToFN.tla

# Additional modes on Min16.tla:
tlc -cleanup -noGenerateSpecTE -config Min16_PropFN.cfg Min16.tla    # False negative: exits 0
tlc -cleanup -noGenerateSpecTE -config Min16_PropFP.cfg Min16.tla    # False positive: exits 13
tlc -cleanup -noGenerateSpecTE -config Min16_PropCrash.cfg Min16.tla # Crash: exits 151
```

## Expected vs Actual

- **`Min16LeadsToFN.tla` (False Negative):** `[[y \in Nat |-> TRUE] EXCEPT ![2] = FALSE][2]` equals `FALSE`, while `x = 1` is visited infinitely often, so `(x = 1) ~> FALSE` is violated (expected exit `13`). TLC drops the `EXCEPT`, evaluates the RHS to `TRUE`, and exits **`0`** (`Model checking completed. No error has been found.`).
- **`Min16_PropFN.cfg` (False Negative):** `<>([[y \in Nat |-> TRUE] EXCEPT ![2] = FALSE][2])` is `<>FALSE` (expected exit `13`), yet TLC exits **`0`**.
- **`Min16_PropFP.cfg` (False Positive):** `<>([[y \in Nat |-> FALSE] EXCEPT ![2] = TRUE][2])` is `<>TRUE` (expected exit `0`), yet TLC exits **`13`** (`Temporal property PropFP was violated.`).
- **`Min16_PropCrash.cfg` (Runtime Error):** `<>[y \in Nat |-> x = y][2]` reduces to `<>(x = 2)` (expected exit `0`), yet TLC exits **`151`** (`In evaluation, the identifier y is either undefined or not an operator.`).

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/liveness/Liveness.java` lines 396-420 (`case OPCODE_fa`):
1. Lines 400-402 check `if (fval instanceof IFcnLambdaValue)` and `if (!fcn.hasRcd())` without checking `excepts == null`, silently dropping all `EXCEPT` updates when descending into `fcn.getBody()`.
2. Line 408 calls `tool.getFcnContext(fcn, args, con, TLCState.Empty, TLCState.Empty, EvalControl.Clear);` and discards the returned `Context`, passing the outer `con` (lacking formal parameter `y`) to `astToLive(tool, (ExprNode) fcn.getBody(), con)` on line 409.
