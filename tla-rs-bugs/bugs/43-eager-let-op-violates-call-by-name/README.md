# 43: Eager evaluation of `LET` definitions and operator arguments violates TLA+ call-by-name semantics

- **Category:** Wrong Evaluation / Runtime Crash on Valid TLA+ (`Head of empty sequence`; unique to `tla-rs`)

## Summary

In TLA+, `LET` bindings and user-defined operator arguments use call-by-name (beta-substitution) semantics: unused or guarded expressions such as `LET hd == Head(q) IN IF Len(q) = 0 THEN TRUE ELSE hd > 0` and `Pick(TRUE, Head(q) > 0)` (where `Pick(a, b) == IF Len(q) = 0 THEN a ELSE b`) must not evaluate `Head(q)` when `q = <<>>`. `tla-rs` evaluates both `LET` definitions and operator arguments eagerly, crashing with `Head of empty sequence` (`exit 1`).

## Reproduction

```bash
tla LazyLetOpMin.tla --config LazyLetOpMin.cfg
tla LazyLetOpMin.tla --config LazyLetOpMin_LetOnly.cfg
tla LazyLetOpMin.tla --config LazyLetOpMin_OpOnly.cfg
```

## Expected vs Actual

- **Expected (TLC):** When `q = <<>>`, `Len(q) = 0` is `TRUE`, so neither `hd` nor `b` (`Head(q) > 0`) is evaluated and both `InvLet` and `InvOp` hold (`exit 0`).
- **Actual (`tla-rs`):** All three configs exit **`1`** with `error: Head of empty sequence` while evaluating the invariant.

## Root Cause

In `src/eval/core.rs` (`Expr::Let` lines `1663-1670`, `Expr::FnCall` lines `866-875`, `Expr::QualifiedCall` lines `1798-1805, 1865-1872`) and `src/eval/candidates.rs`:312-326 (`bind_params`): `tla-rs` eagerly calls `eval(...)` on `LET` binding definitions and operator argument expressions before evaluating the `LET` body or operator body.

## Upstream Fix & Rollout Status

- **Released `v0.24.12` (crates.io `tla-checker` / GitHub Releases, `4bc7c52f`, 2026-12-09):** **Not rolled out** (3/3 cases still reproduce).
- **Upstream `main` (`c58cb4fb`, `0.24.13`, UNRELEASED):** **FIXED for `repro.sh` (3/3 error-deferral cases pass; caveat on eager side effects)** by commit `0872114` (*"evaluate an operator argument or LET definition that fails only where it is used (#307)"*, merged 2026-12-11, fixes `#296`, **not yet published in any release**). Note: `0872114` catches and defers evaluation errors rather than truly delaying evaluation — an unused `LET`/`Op` argument containing `TLCSet(1, 99)` still executes eagerly and mutates register state on `main @ c58cb4fb` (whereas TLC and local `f5c66f0` do not).
- **Local fuzzing fork:** Fixed via true call-by-need thunks in commit `f5c66f0`.
