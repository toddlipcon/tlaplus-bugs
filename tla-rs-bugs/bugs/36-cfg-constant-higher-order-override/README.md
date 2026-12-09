# 36: `CONSTANT Op(_, _)` higher-order operator override in `.cfg` rejected

- **Category:** Wrong Rejection / Config Override Error on Valid TLA+ Declaration (unique to `tla-rs`; distinct from bugs `27` and `35`)

## Summary

`CONSTANT Combine(_, _)` declares a 2-argument constant operator, which `CONSTANT Combine <- MyComb` overrides with `MyComb(a, b)`. Because `parse_param` discards `(_, _)` and records `Combine` in `self.constants` as a 0-arity constant, `tla-rs` routes `Combine <- MyComb` through value substitution and rejects `MyComb` because it takes parameters.

## Reproduction

```bash
tla ConstOpOverrideMin.tla --config ConstOpOverrideMin.cfg
```

## Expected vs Actual

- **Expected (TLC):** `Combine(2, 3)` evaluates `2 + 3 = 5`, `Inv` holds, and TLC exits **`0`**.
- **Actual (`tla-rs`):** Exits **`1`** (`error: substitution 'Combine <- MyComb': 'MyComb' takes parameters, and a constant can only be replaced by a definition without them`).

## Root Cause

`parse_param` (`src/parser/spec.rs`:535-551, called from `parse_declared_names` at line 498) discards `(_, _)` at lines 541-549 and pushes `"Combine"` to `self.constants` (line 516). `src/main.rs`:922-929, `override_operators` (`src/config.rs`:785-789), and `apply_config` (`src/config.rs`:949-964) skip operator overrides whenever `spec.constants.contains(name)`, routing `Combine <- MyComb` into `spec.constant_substitutions` -> `substituted_value` (`src/checker.rs`:539-541).
