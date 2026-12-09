# 09: `ASSUME` statements in `EXTENDS` modules are silently ignored

- **Category:** Soundness Bug (False Negative / Unchecked Assumptions; unique to `tla-rs`)

## Summary

`EXTENDS ExtBad` incorporates all declarations and `ASSUME` statements of `ExtBad`. When `ExtBad` contains `ASSUME FALSE`, `tla-rs` omits merging extended modules' `assumes` into the main specification and exits `0` instead of reporting an assumption violation.

## Reproduction

```bash
tla AssumeExtendsMin.tla --config AssumeExtendsMin.cfg
```

## Expected vs Actual

- **Expected (TLC):** Exits **`10`** (`Error: Assumption ... of module ExtBad is false.`).
- **Actual (`tla-rs`):** Silently ignores `ASSUME FALSE` in `ExtBad` and exits **`0`** (`Model checking complete. No errors found.`).

## Root Cause

`load_module_extends` (`src/checker.rs`:416-464) and `collect_declarations` (`src/modules.rs`:391-424) merge `vars`, `constants`, `definitions`, and `instances` from extended modules without merging `module.assumes` into `spec.assumes` checked at `src/checker.rs`:717-729.
