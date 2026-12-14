# 34: `parse_unchanged` rejects nested tuple `UNCHANGED << <<x>>, y >>` and `UNCHANGED (<<x, y>>)`

- **Category:** Wrong Rejection / Parser Error on Valid TLA+ Syntax (unique to `tla-rs`)

## Summary

`UNCHANGED e` accepts arbitrary expressions including nested tuples `<< <<x>>, y >>` and parenthesized expressions `(<<x, y>>)`. `tla-rs`'s `parse_unchanged` only allows flat identifier tokens inside `<< ... >>` or a bare identifier/qualified call immediately after `UNCHANGED`, rejecting valid specs at parse time.

## Reproduction

```bash
tla UnchExprMin.tla --config UnchExprMin.cfg
tla UnchParensMin.tla --config UnchParensMin.cfg
```

## Expected vs Actual

- **Expected (TLC):** Both specs pass (`exit 0`, `Model checking completed. No error has been found.`).
- **Actual (`tla-rs`):**
  - `UnchExprMin.tla`: exits **`1`** (`unexpected '<<' (expected identifier, found '<<')`).
  - `UnchParensMin.tla`: exits **`1`** (`unexpected '(' (expected identifier, found '(')`).

## Root Cause

`parse_unchanged` (`src/parser/primary.rs`:702-763) expects flat `Token::Ident` tokens inside `<< ... >>` (lines 707-711) and right after `UNCHANGED` (line 716) rather than parsing general expressions.

## Upstream Fix & Rollout Status

- **Released `v0.24.12` (crates.io `tla-checker` / GitHub Releases, `4bc7c52f`, 2026-12-09) & `main @ c58cb4fb`:** **PARTIALLY FIXED (1/2 rolled out)**:
  - `UNCHANGED (<<x, y>>)` (`UnchParensMin.tla`) **FIXED AND RELEASED in `v0.24.12`** by commit `2677793` (*"parse a parenthesised UNCHANGED operand and a parenthesised [A]_v under [] (#426)"*, merged 2026-12-09, fixes `#250`).
  - Nested tuple `UNCHANGED << <<x>>, y >>` (`UnchExprMin.tla`) **STILL REPROS** on both `v0.24.12` and `main @ c58cb4fb` (related issue `#357`).
- **Local fuzzing fork:** Both cases fixed in commit `0439c68`.
