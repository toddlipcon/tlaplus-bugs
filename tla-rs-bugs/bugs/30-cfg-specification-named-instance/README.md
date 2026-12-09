# 30: `SPECIFICATION` fails when referencing named `INSTANCE` definition `M!SpecDirect`

- **Category:** Wrong Rejection / Config Specification Resolution Failure (unique to `tla-rs`)

## Summary

In `NamedInstSpecMin`, `Spec == M!SpecDirect` wraps a full `Init /\ [][Next]_v /\ WF_v(...)` specification defined inside an instantiated module `M`. Because `apply_config` runs `resolve_specification` *before* `prepare_spec` resolves named instances, and `Normalizer` does not traverse `Expr::QualifiedCall`, `tla-rs` rejects `SPECIFICATION Spec` with `expected Init /\ [][Next]_vars form`.

## Reproduction

```bash
tla NamedInstSpecMin.tla --config NamedInstSpecMin.cfg --check-liveness
```

## Expected vs Actual

- **Expected (TLC):** Expands `M!SpecDirect` with `v <- x` and exits **`0`** (`Model checking completed. No error has been found.`).
- **Actual (`tla-rs`):** Exits **`1`** (`error applying NamedInstSpecMin.cfg: SPECIFICATION 'Spec': expected Init /\ [][Next]_vars form`).

## Root Cause

`apply_config` -> `resolve_specification` (`src/config.rs`:1329-1391) runs in `src/main.rs`:944 before `prepare_spec` resolves named instances (`src/checker.rs`:644), and `Normalizer::normalize` / `inline_temporal_definitions` (`src/ast.rs`:942-949) does not inline `Expr::QualifiedCall`.
