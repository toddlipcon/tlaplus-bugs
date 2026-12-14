# 39: `paren_depth > 0` disables junction-list column alignment, breaking `CASE`, `=>`, `IF/ELSE`, and `\/` inside `(...)`

- **Category:** Parser Soundness Bug (Silent False Negatives, Bogus Transitions, & Spurious Errors; unique to `tla-rs`)

## Summary

TLA+ bulleted `/\` and `\/` junction lists still rely on column indentation even when enclosed in parentheses `(...)`. Because `tla-rs` explicitly disables junction-list column alignment checks whenever `self.paren_depth > 0`, subsequent `/\` bullets at the outer column get swallowed into preceding `CASE ... [] OTHER -> ...`, `=> ...`, `IF ... ELSE ...`, or nested `\/ ...` subexpressions. This causes silent `exit 0` false negatives, bogus `Next` transitions violating invariants, and spurious `variable(s) not assigned in action Next` errors.

## Reproduction

```bash
# Silent false negatives (exit 0 instead of 12):
tla ParenCaseFN.tla --config ParenCaseFN.cfg --allow-deadlock
tla ParenImpliesFN.tla --config ParenImpliesFN.cfg --allow-deadlock
tla ParenIfFN.tla --config ParenIfFN.cfg --allow-deadlock
tla ParenOrFN.tla --config ParenOrFN.cfg --allow-deadlock

# False-positive violation via impossible transition (0, 0) -> (1, 1) (exit 1 instead of 0):
tla ParenCaseNextFP.tla --config ParenCaseNextFP.cfg --allow-deadlock

# Spurious error "variable(s) not assigned in action Next: z" (exit 1 instead of 0):
tla ParenCaseAssignErr.tla --config ParenCaseAssignErr.cfg --allow-deadlock
```

## Expected vs Actual

- **Expected (TLC):** `ParenCaseFN`, `ParenImpliesFN`, `ParenIfFN`, and `ParenOrFN` end with `/\ x = 99` as a top-level conjunct inside `(...)` and violate `Inv` (`exit 12`). `ParenCaseNextFP` requires `/\ y' = 2`, so `Inv == y /= 1` holds (`exit 0`, 1 state). `ParenCaseAssignErr` assigns `z' = 99` outside the `CASE` (`exit 0`, 3 states).
- **Actual (`tla-rs`):**
  - `ParenCaseFN`, `ParenImpliesFN`, `ParenIfFN`, and `ParenOrFN` absorb `/\ x = 99` into the skipped `OTHER` / implication / `ELSE` / `\/` branch, evaluate `Inv` to `TRUE`, and exit **`0`** (`Model checking complete. No errors found.`).
  - `ParenCaseNextFP` absorbs `/\ y' = 2` into `[] OTHER -> ...`, takes an impossible transition `(0, 0) -> (1, 1)`, and exits **`1`** (`Invariant 0 (Inv) violated!`).
  - `ParenCaseAssignErr` absorbs `/\ z' = 99` into `[] OTHER -> ...` and errors (`exit 1`: `variable(s) not assigned in action Next: z`).

## Root Cause

In `src/parser/lexing.rs`:41-44, 160-165 (`col_mismatch` returns `false` whenever `self.paren_depth > 0`) and `src/parser/expr.rs`:91, 132-138, 144, 149, 166, 197, 204, 265 (`at_enclosing_bullet()`, `parse_or`, `parse_and_conjunct`, `parse_infix_and_operand`, and `parse_and` gate column alignment checks on `self.paren_depth == 0`).

## Upstream Fix & Rollout Status

- **Upstream `fabracht/tla-rs` (`v0.24.12` released & `main @ c58cb4fb`):** **Unfixed** (6/6 cases still reproduce; tracked in open issue `#455`).
- **Local fuzzing fork (`b070151`):** Still reproduces (6/6).
