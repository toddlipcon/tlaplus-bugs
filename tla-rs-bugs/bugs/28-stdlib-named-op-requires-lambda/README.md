# 28: `SelectSeq` and `BagOfAll` reject named 1-arg operators, requiring literal `LAMBDA`

- **Category:** Wrong Rejection / Unsupported Standard-Module Usage (unique to `tla-rs`)

## Summary

Both `Sequences!SelectSeq(s, Test(_))` and `Bags!BagOfAll(F(_), B)` accept any 1-argument named operator in TLA+/TLC. `tla-rs` pattern-matches only literal `Expr::Lambda` expressions and rejects valid named operators like `IsPos` or `Inc`.

## Reproduction

```bash
tla NamedOpStdlibMin.tla --config NamedOpStdlibMin.cfg
tla BagOfAllNamed.tla --config BagOfAllNamed.cfg
```

## Expected vs Actual

- **Expected (TLC):** Both pass (`exit 0`, `Model checking completed. No error has been found.`).
- **Actual (`tla-rs`):**
  - `NamedOpStdlibMin.tla`: exits **`1`** (`error: SelectSeq test must be a LAMBDA expression`).
  - `BagOfAllNamed.tla`: exits **`1`** (`error: BagOfAll requires a LAMBDA expression`).

## Root Cause

`Expr::SelectSeq` (`src/eval/core.rs`:1191-1217) and `Expr::BagOfAll` (`src/eval/core.rs`:1566-1604) pattern-match only `Expr::Lambda(params, body)` instead of resolving and applying arbitrary 1-argument operator definitions.

## Upstream Fix & Rollout Status

- **Released `v0.24.12` (crates.io `tla-checker` / GitHub Releases, `4bc7c52f`, 2026-12-09):** **Not rolled out** (2/2 cases still reproduce).
- **Upstream `main` (`c58cb4fb`, `0.24.13`, UNRELEASED):** **PARTIALLY FIXED**:
  - `SelectSeq` (`NamedOpStdlibMin.tla`) **FIXED** by commit `b4439de` (PR `#388` / `#212`, merged 2026-12-11, **not yet released**).
  - `BagOfAll` (`BagOfAllNamed.tla`) **STILL REPROS** (`error: BagOfAll requires a LAMBDA expression`).
- **Local fuzzing fork (`b070151`):** Both cases still reproduce.
