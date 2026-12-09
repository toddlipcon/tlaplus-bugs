# 10: `LOCAL` definitions and `LOCAL` named `INSTANCE`s leak across `EXTENDS`

- **Category:** Soundness Bug (Module Scoping Unsoundness vs SANY; unique to `tla-rs`)

## Summary

`LOCAL` operator definitions (`LOCAL Secret == 40`) and `LOCAL` named instances (`LOCAL M == INSTANCE ModInner`) must remain private to their defining module and not be exported across `EXTENDS`. In `tla-rs`, the parser drops the `local` flag on `LOCAL <Ident> ...`, exposing both `Secret` and `M!Val` to any extending module.

## Reproduction

```bash
tla LocalLeakMin.tla --config LocalLeakMin.cfg
tla Mod_LocalInstLeak.tla --config Mod_LocalInstLeak.cfg
```

## Expected vs Actual

- **Expected (TLC / SANY):** Both specs fail semantic analysis (`exit 150`: `Unknown operator: 'Secret'` / `Unknown operator: 'M!Val'`).
- **Actual (`tla-rs`):** Both silently accept the leaked `LOCAL` symbols and exit **`0`** (`Model checking complete. No errors found.`).

## Root Cause

In `src/parser/spec.rs`:94-106, `Token::Local` only handles `LOCAL INSTANCE` (unnamed instances). For `LOCAL Secret == 40` or `LOCAL M == INSTANCE ModInner`, `*self.peek()` is `Token::Ident(_)` and calls `self.skip_to_next_definition()` (`src/parser/lexing.rs`:245-260). Because `at_unit_start()` (`src/parser/lexing.rs`:336-360) is immediately `true` on `Ident == ...`, `skip_to_next_definition()` returns without consuming a token, parsing the declaration with `local: false`, so `load_module_extends` (`src/checker.rs`:437-461) / `collect_declarations` (`src/modules.rs`:403-422) export it across `EXTENDS`.
