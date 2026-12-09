# 23: `Tool.java` `OPCODE_cdot` (`\cdot`) passes outer `acts` to `args[0]` and leaks `s0` via `s0.copyWith(s1)`

- **Category:** TLC Soundness Bug (False Negative `exit 0` on violated `Inv`, Bogus Deadlock `exit 11`, & `ENABLED` False Negative)

## Summary

Under TLC's documented `-Dtlc2.tool.impl.Tool.cdot=true` mode for action composition `\cdot`, two bugs in `OPCODE_cdot` break `/\` commutativity and drop valid transitions:
1. `getNextStatesApplSwitch` passes the outer remaining conjuncts `acts` into `args[0]` (`A`), filtering the intermediate state `t` using constraints meant for the final state `u` (`(A \cdot B) /\ (x' = 2)` prunes `t.x = 1`, missing `x = 2, y = 11` with `exit 0`).
2. Both `getNextStatesApplSwitch` and `enabledApplImpl` initialize the intermediate state as `TLCState t = s0.copyWith(s1)`, copying **`s0`'s** unprimed variable values into `t` for any variable bound in `s1` (`(x' = 2) /\ (A \cdot B)` pre-binds `t.x = s0.x = 0`, killing `A`'s `x' \in {1, 2}` transitions with `exit 11` Deadlock and making `ENABLED` return `FALSE`).

## Reproduction

```bash
JAVA_TOOL_OPTIONS="-Dtlc2.tool.impl.Tool.cdot=true" tlc -cleanup -noGenerateSpecTE -config Cdot_Base.cfg CdotMin.tla  # Baseline: exits 12
JAVA_TOOL_OPTIONS="-Dtlc2.tool.impl.Tool.cdot=true" tlc -cleanup -noGenerateSpecTE CdotMin.tla                        # NextLHS FN: exits 0!
JAVA_TOOL_OPTIONS="-Dtlc2.tool.impl.Tool.cdot=true" tlc -cleanup -noGenerateSpecTE -config Cdot_RHS.cfg CdotMin.tla   # NextRHS Deadlock: exits 11!
JAVA_TOOL_OPTIONS="-Dtlc2.tool.impl.Tool.cdot=true" tlc -cleanup -noGenerateSpecTE -config Cdot_InvEnRHS.cfg CdotEnMin.tla # ENABLED FALSE: exits 12!
```

## Expected vs Actual

`A \cdot B` already determines `x' = 2` via `B`, and `/\` commutes, so `NextBase`, `NextLHS`, and `NextRHS` all reach `x = 2 /\ y = 11` and must violate `Inv` (`exit 12`), while `InvEnBase`, `InvEnLHS`, and `InvEnRHS` must all pass (`exit 0`).
- **`Cdot_Base`:** Exits `12` (`Inv` violated at `x = 2, y = 11`).
- **`CdotMin.cfg` (`NextLHS`):** Exits **`0`** (`Model checking completed. No error has been found.`) — silent false negative!
- **`Cdot_RHS` (`NextRHS`):** Exits **`11`** (`Error: Deadlock reached`) — produces 0 transitions!
- **`Cdot_InvEnRHS`:** Exits **`12`** (`ENABLED` returns `FALSE`, whereas `InvEnBase` and `InvEnLHS` return `TRUE`).

## Root Cause

- `tlatools/org.lamport.tlatools/src/tlc2/tool/impl/Tool.java`:1503 (`getNextStatesApplSwitch`, `case OPCODE_cdot`): passes `acts` into `args[0]` (`this.getNextStates(action, args[0], acts, c, s0, t, iss, cm)`), even though `args[1]` already receives `acts` at line 1513 (contrast `enabled` at line 3378, which passes `ActionItemList.Empty`).
- `Tool.java`:1499 and 3376: both initialize `TLCState t = s0.copyWith(s1);`. Per `tlatools/org.lamport.tlatools/src/tlc2/tool/TLCState.java`:228-238, `s0.copyWith(s1)` copies `s0`'s values for variables bound in `s1`, pre-binding `t.x = s0.x` before `args[0]` runs (contrast `Tool.java`:2786: `// not t = s0.copyWith(s1); !`).
