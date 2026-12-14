# 39: `OPCODE_domain` omits `EvalControl.KeepLazy`, eagerly evaluating finite function bodies

- **Category:** Evaluation Bug (Spurious Runtime Error `exit 75` on `DOMAIN [i \in S |-> e]`)
- **Discovered by:** FuzzTLA differential fuzzing campaign

## Summary

In TLA+, `DOMAIN [i \in S |-> e]` equals `S` regardless of the function body `e` (e.g., an underspecified `CASE` arm). However, `Tool.java` evaluates the argument of `OPCODE_domain` without `EvalControl.setKeepLazy(control)`. For any finite (`Reducible`) domain `S`, `OPCODE_fc` therefore calls `fval.toFcnRcd()` and eagerly evaluates `e` on every element of `S`, crashing with `exit 75` even though the exact same `DOMAIN` expression over an infinite domain (`Nat`) stays lazy and succeeds.

## Reproduction

```bash
# Crashes TLC with exit 75 ("Attempted to evaluate a CASE with no conditions true"):
tlc -cleanup -noGenerateSpecTE TlcDomainLazy.tla

# Control with infinite domain Nat stays lazy and finds the Inv violation (exit 12):
tlc -cleanup -noGenerateSpecTE DomainLazyNat.tla
```

## Expected vs Actual

- **`TlcDomainLazy.tla`:** `DOMAIN [i \in BOOLEAN |-> (CASE i -> 1)]` equals `BOOLEAN`, so `\E a \in BOOLEAN : x' = 1` transitions `x = 0 -> x = 1` and violates `Inv == x = 0` (expected exit `12`). TLC instead evaluates `CASE FALSE -> 1` and crashes with exit **`75`** (`Attempted to evaluate a CASE with no conditions true`).
- **`DomainLazyNat.tla` (control):** Replacing `BOOLEAN` with `Nat` keeps the function as a `FcnLambdaValue`, so `1 \in DOMAIN ...` succeeds and violates `Inv` (exit **`12`**).

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/impl/Tool.java`:
- `OPCODE_domain` (lines 2569-2577) evaluates `this.eval(args[0], c, s0, s1, control, cm)` without `EvalControl.setKeepLazy(control)`.
- `OPCODE_fc` (lines 2377-2380) checks `if (isFcnRcd && !EvalControl.isKeepLazy(control))` and eagerly materializes `fval.toFcnRcd()` whenever the domain is finite (`Reducible`), evaluating `fbody` at every domain point even though only `getDomain()` is needed.

## Upstream Fix & Rollout Status

- **Status:** Unfixed on upstream `tlaplus/tlaplus` `master` (`5b5eae3b`, 2026-12-13), `v1.8.0` prerelease / `rolling`, `v1.7.4`, and baseline `40a7882d`. No open upstream issue or PR found as of 2026-12-13.
