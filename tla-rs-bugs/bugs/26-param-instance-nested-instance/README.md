# 26: Parameterized `INSTANCE` fails to resolve nested named `INSTANCE`

- **Category:** Wrong Rejection / Module Instance Resolution Failure (unique to `tla-rs`)

## Summary

When a parameterized instance `P(k) == INSTANCE OuterMod WITH K <- k` instantiates a module containing a nested named instance `J == INSTANCE InnerMod WITH A <- K`, `tla-rs` skips expanding nested instances for parameterized instances, failing with `error: instance J not found`.

## Reproduction

```bash
tla ParamInstNestedMin.tla --config ParamInstNestedMin.cfg
```

## Expected vs Actual

- **Expected (TLC):** `P(3)!Val` resolves `J!Res` with `A <- 3`, sets `x = 3`, and exits **`0`**.
- **Actual (`tla-rs`):** Prints `Resolved 1 instance(s)` then exits **`1`** (`error: instance J not found`).

## Root Cause

`prepare_spec` (`src/checker.rs`:671-684) only expands `declared_instances` when `inst.params.is_empty()` (line 672), and `is_nested_instance` (`src/modules.rs`:891-895) + `resolve_instance_list` (`src/modules.rs`:994-1008) store parameterized instances without creating scoped nested instances or renaming `J!...` inside `module_defs`.
