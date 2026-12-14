# 28: `Tool.java` `OPCODE_fa` in `Next` and `ENABLED` ignores `FcnLambdaValue.state`/`pstate`/`control`

- **Category:** TLC Soundness Bug (False Negative in BFS, DFID, Simulation, & `ENABLED`; Bogus Transition `exit 12`)

## Summary

In a flat single-module specification (with no `INSTANCE`, `LAMBDA`, or `EXCEPT`), applying a primed function literal `([i \in {1} |-> i = x])'[1]` inside `Next` or `ENABLED` evaluates the function body in the **unprimed** state `s0` instead of the primed state `s1`. This causes silent false negatives (`exit 0` on violated invariants across BFS, DFID, Simulation, and `ENABLED`) as well as impossible transitions (`exit 12` on satisfied invariants).

## Reproduction

```bash
# False negative in Next (BFS, DFID, and Simulation all exit 0 on violated Inv!):
tlc -cleanup -noGenerateSpecTE FlatFcnPrimeAll.tla
tlc -dfid 5 -cleanup -noGenerateSpecTE FlatFcnPrimeAll.tla
tlc -simulate num=5 -cleanup -noGenerateSpecTE FlatFcnPrimeAll.tla

# False negative in ENABLED (exits 0 on violated Inv!):
tlc -cleanup -noGenerateSpecTE -config FlatFcnPrimeAll_NextEnFN.cfg FlatFcnPrimeAll.tla

# Bogus transition / False positive (takes impossible transition and exits 12!):
tlc -cleanup -noGenerateSpecTE -config FlatFcnPrimeAll_NextFP.cfg FlatFcnPrimeAll.tla
```

## Expected vs Actual

Under `x = 0 /\ x' = 1`:
- `([i \in {1} |-> i = x])'[1]` equals `(1 = x') = (1 = 1) = TRUE`, so `NextFN` and `NextEnFN` reach `y = 1` and must violate `Inv == y = 0` (expected exit `12`). TLC evaluates `i = x` in `s0` (`1 = 0 = FALSE`), drops the transition, and exits **`0`** (`Model checking completed. No error has been found.`).
- Conversely, `([i \in {1} |-> x = 0])'[1]` equals `(x' = 0) = (1 = 0) = FALSE`, so `NextFP` cannot change `y` (`Inv` holds, expected exit `0`). TLC evaluates `x = 0` in `s0` (`0 = 0 = TRUE`), takes the impossible transition to `(x = 1, y = 1)`, and exits **`12`**.

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/impl/Tool.java`:
1. In `getNextStatesApplSwitch` (`OPCODE_fa`, lines 1263-1273) and `enabledApplImpl` (`OPCODE_fa`, lines 3230-3242), `args[0]` (`([i \in {1} |-> ...])'`) is evaluated with `EvalControl.KeepLazy` (lines 1265, 3232).
2. `OPCODE_prime` (`Tool.java`:2736) evaluates `[i \in {1} |-> ...]` with `s0 := s1`, `s1 := TLCState.Null`, and `EvalControl.setPrimedIfEnabled(control)`, producing a `FcnLambdaValue` with `fcn.fcnRcd == null`, `fcn.state == s1` (the primed state), and `fcn.pstate == TLCState.Null`.
3. When `fcn.fcnRcd == null`, `OPCODE_fa` calls `getFcnContext(fcn, args, c, s0, s1, ..., cm)` (lines 1269, 3238) and dispatches directly to `this.getNextStates(action, fcn.body, acts, c1, s0, s1, nss, fcn.cm)` (line 1270) or `this.enabled(fcn.body, acts, c1, s0, s1, cm)` (line 3239) — passing the caller's unprimed `(s0, s1)` instead of `(fcn.state, fcn.pstate)` and discarding `fcn.control`. (Distinct from bug `01`, which is the missing `fcn.excepts == null` check.)

## Upstream Fix & Rollout Status

- **Status:** Unfixed on upstream `tlaplus/tlaplus` `master` (`5b5eae3b`, 2026-12-13: 5/5 checks still reproduce), `v1.8.0` prerelease / `rolling`, `v1.7.4`, and baseline `40a7882d`. Tracked by open issue `#1532` (2026-12-03) + unmerged PR `#1545` (opened 2026-12-11, includes `PrimedFcnApplyTest`).
