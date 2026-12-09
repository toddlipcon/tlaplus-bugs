# 04: PlusCal `ExplodeCallReturn` fails to restore caller parameters on tail call (TLC false negative)

- **Category:** PlusCal Compiler / TLC Soundness Bug (False Negative)

## Summary

When a PlusCal procedure `P(a)` executes a tail call `call Q(); return;` (calling a different procedure `Q` immediately before `return;`), the PlusCal translator restores `P`'s local variables from `Head(stack)` before replacing the top stack frame with `Q`'s frame, but fails to restore `P`'s formal parameters (`a`). If `P(1)` called `P(2)` and `P(2)` tail-calls `Q()`, returning from `Q()` lands back in `P(1)` with `a = 2` instead of `a = 1`.

## Reproduction

```bash
# Run TLC directly on the translated spec (contains both PlusCal source & translation):
tlc -cleanup -noGenerateSpecTE TestPcalTailCallFN.tla

# Optional: regenerate the translation with pcal on a copy of the file:
pcal TestPcalTailCallFN.tla
```

## Expected vs Actual

Execution trace:
1. `Main` calls `P(1)` (saving `pc = "Done"` on `stack`, setting `a = 1`).
2. `P(1)` at `P1` sees `a = 1`, pushes `[procedure |-> "P", pc |-> "P2", a |-> 1]`, and recursively calls `P(2)` (`a' = 2`).
3. `P(2)` at `P1` takes the `else` branch and executes `call Q(); return;`.
4. `Q()` runs `Q1` -> `Q2` -> `return;`, returning to `P(1)` at `P2`, where `a` MUST be `1`, setting `bad := TRUE` and violating `NoBad == ~bad` (expected `tlc` exit `12`).

**Actual:** In `P1`'s `ELSE` branch, `pcal` generates:
```tla
ELSE /\ stack' = << [ procedure |->  "Q",
                      pc        |->  Head(stack).pc ] >>
                   \o Tail(stack)
     /\ pc' = "Q1"
     /\ a' = a
```
Because `a' = a` instead of `a' = Head(stack).a`, `P(1)`'s `a = 1` on `Head(stack)` is overwritten and lost. At `P2`, `a` remains `2`, `bad` stays `FALSE`, and `tlc` exits **`0`** (`Model checking completed. No error has been found.`, `8 states generated, 7 distinct states found`). (Replacing `if a = 1 then bad := TRUE; end if;` with `assert a = 1;` triggers a spurious assertion failure, exit `14`.)

## Root Cause

In `tlatools/org.lamport.tlatools/src/pcal/PcalTranslate.java` lines 1338-1418 (`ExplodeCallReturn`): when `!ast.from.equals(ast.to)`, lines 1339-1358 restore local procedure declarations (`peFrom.decls`) from `Head(stack)` before overwriting `Head(stack)` (lines 1366-1417), but completely omit restoring formal parameters (`peFrom.params`) — unlike `ExplodeReturn` (lines 1194-1252), which restores both `pe.decls` and `pe.params`.
