# 10: SANY `AtNode.levelCheck` ignores `EXCEPT` selector level, allowing `@'` and `UNCHANGED @`

- **Category:** SANY Level-Check Unsoundness (accepts illegal double-primed expressions)

## Summary

In `[f EXCEPT ![c] = e]`, `@` stands for `f[c]`, whose level is `max(level(f), level(c))`. When selector `c` is an action-level expression such as `x'` (level 2), `@` has level 2, so `@'` (`(f[x'])'`) and `UNCHANGED @` are illegal double-primed / action-inside-`UNCHANGED` expressions. SANY silently accepts `@'`, `UNCHANGED @`, and unconstrained `Op(x')`, and TLC executes them without error.

## Reproduction

```bash
tlc -cleanup -noGenerateSpecTE SanyAt.tla

# Optional standalone SANY check:
tla2sany -error-codes SanyAt.tla
```

## Expected vs Actual

- **Expected:** SANY must reject `Op(x')` and `B == [[i \in {1, 2} |-> i] EXCEPT ![x'] = UNCHANGED @]` with a level error (`tlc` exit `150`, `tla2sany -error-codes` exit `4`), just as it rejects `([i \in {1, 2} |-> i][x'])'`.
- **Actual:** SANY reports 0 semantic/level errors and `tlc` completes model checking with exit **`0`** (`Model checking completed. No error has been found.`).

## Root Cause

In `tlatools/org.lamport.tlatools/src/tla2sany/semantic/AtNode.java`:84-122, `AtNode.levelCheck` iterates over `args = this.exceptRef.getArgs()` and breaks at `if (args[i] == this.exceptComponentRef) break;` (lines 89, 97, 105, 112, 119) *before* merging the selector `this.exceptComponentRef.getArgs()[0]` (`C` / `x'`) into `this.level`, `levelParams`, `allParams`, `levelConstraints`, `argLevelConstraints`, and `argLevelParams`. (Additionally, `nonLeibnizParams` is never populated.)

## Upstream Fix & Rollout Status

- **Status:** Unfixed on upstream `tlaplus/tlaplus` `master` (`5b5eae3b`, 2026-12-13), `v1.8.0` prerelease / `rolling`, `v1.7.4`, and baseline `40a7882d`. Tracked by open issue `#1521` (2026-11-27) + unmerged PR `#1546` (opened 2026-12-12, adds TLC startup `PrimedAtCheck`, though it does not fix standalone SANY `AtNode.levelCheck`).
