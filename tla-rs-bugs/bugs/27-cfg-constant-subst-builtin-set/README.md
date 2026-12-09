# 27: Config `CONSTANT Name <- BuiltinSet` (`Nat`/`Int`/`BOOLEAN`/`STRING`) rejected

- **Category:** Wrong Rejection / Config Substitution Failure (unique to `tla-rs`)

## Summary

Both TLC and `tla-rs` `CLI_GUIDE.md:84` document `CONSTANT Name <- Def` where `Def` may be a built-in set such as `Nat`, `Int`, `BOOLEAN`, or `STRING`. While `tla-rs` handles built-in sets for operator overrides, `CONSTANT` substitutions look up targets only in `defs` and reject `Nat` and `BOOLEAN`.

## Reproduction

```bash
tla ConstSubBuiltinMin.tla --config ConstSubBuiltinMin.cfg
```

## Expected vs Actual

- **Expected (TLC):** Exits **`0`** (`Model checking completed. No error has been found.`).
- **Actual (`tla-rs`):** Exits **`1`** (`error: substitution 'S <- Nat': no definition 'Nat'`).

## Root Cause

`override_operators` (`src/config.rs`:812-813) recognizes `"Nat" | "Int" | "BOOLEAN" | "STRING"` for operator overrides, whereas `CONSTANT` substitutions route to `spec.constant_substitutions` (`src/config.rs`:949-964) and `substituted_value` (`src/checker.rs`:524-546, line 535) checks only `defs` instead of `domains`.
