# 35: Config operator override `CONSTANT Op <- BuiltinOp` (`Len`) rejected

- **Category:** Wrong Rejection / Config Override Error (unique to `tla-rs`; distinct from bug `27`)

## Summary

Both TLC and `tla-rs` `CLI_GUIDE.md:84` support substituting a specification operator with a standard-module built-in operator (`CONSTANT MyLen <- Len`). While `override_operators` recognizes `builtin_arity` on the left-hand side (`MyLen`), it omits `builtin_arity` when resolving the right-hand side (`Len`), rejecting the substitution with `no definition 'Len'`.

## Reproduction

```bash
tla OverrideBuiltinMin.tla --config OverrideBuiltinMin.cfg
```

## Expected vs Actual

- **Expected (TLC):** `MyLen(<<1, 2>>)` evaluates `Len(<<1, 2>>) = 2`, `Inv` holds, and TLC exits **`0`**.
- **Actual (`tla-rs`):** Exits **`1`** (`error applying OverrideBuiltinMin.cfg: substitution 'MyLen <- Len': no definition 'Len'`).

## Root Cause

`override_operators` (`src/config.rs`:799-839) checks `crate::parser::builtin_arity(name)` for the LHS (line 801), yet for the replacement `target` (lines 812-833) checks only `"Nat" | "Int" | "BOOLEAN" | "STRING"`, `spec.constants`, and `spec.definitions.get(target)`, omitting `builtin_arity(target)`.
