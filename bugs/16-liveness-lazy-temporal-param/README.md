# 16: `Liveness.astToLiveAppl` fails to unwrap `LazyValue` bound to temporal operator parameters

- **Category:** Internal Crash / Rejected Valid Spec (`EC.TLC_LIVE_CANNOT_HANDLE_FORMULA`)

## Summary

Passing a temporal formula as an argument to a user-defined temporal operator (`Op(P) == <>P`, `Prop == Op(<>(x = 0))`) fails during liveness translation because `astToLiveAppl` does not unwrap `LazyValue` bindings.

## Reproduction

```bash
tlc -cleanup -noGenerateSpecTE LazyTemporalParam.tla
```

## Expected vs Actual

- **Expected:** `Op(<>(x = 0))` expands to `<><>(x = 0)`, which holds on `x = 0` (`exit 0`).
- **Actual:** Exits **`255`** with `Error: TLC cannot handle the temporal formula line 5, col 12 to line 5, col 12 of module LazyTemporalParam`.

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/liveness/Liveness.java`:190-301:
1. Expanding `Op(<>(x = 0))` binds `P` via `tool.getVal(args[i], con, false)` (line 261), creating a `LazyValue` wrapping `<>(x = 0)`.
2. Translating `<>P` calls `tool.lookup(opNode, con, false)` (line 190), receiving that `LazyValue`.
3. Lines 192-293 only handle `OpDefNode` and `IBoolValue`, falling through to lines 295-301 where `Specs.getLevel(expr, con)` returns `TemporalLevel` (`> ActionLevel`) and aborts with `Assert.fail(EC.TLC_LIVE_CANNOT_HANDLE_FORMULA)` at line 298.
