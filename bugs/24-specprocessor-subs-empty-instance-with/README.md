# 24: `SpecProcessor` `subs.isEmpty()` check rejects valid parameterized operators inside `INSTANCE ... WITH`

- **Category:** Spec Processor / False Rejection & Crashes on Valid `INSTANCE WITH` Specifications and Properties

## Summary

In `SpecProcessor.processConfigSpec` and `processConfigProps`, inlining a parameterized operator (`arity > 0`) is guarded by `&& subs.isEmpty()`. When a specification or temporal/action property references a parameterized wrapper inside an `INSTANCE SubSP WITH ...` (`M!SpecWrapWF`, `M!SWrap`, `M!PActWrap`), `subs` is non-empty, so `SpecProcessor` refuses to expand `MyWF(NextAct)`, `S(1)`, or `PAct(C + 2)` and fails with bogus errors (`exit 255` or `exit 151`), whereas the semantically identical direct calls pass/check cleanly.

## Reproduction

```bash
tlc -cleanup -noGenerateSpecTE -config SP_DirectWF.cfg MainSP.tla   # Passes: exit 0
tlc -cleanup -noGenerateSpecTE MainSP.tla                          # SpecWrapWF: crashes exit 255
tlc -cleanup -noGenerateSpecTE -config SP_DirectS.cfg MainSP.tla    # Violates PropLive: exit 13
tlc -cleanup -noGenerateSpecTE -config SP_WrapS.cfg MainSP.tla      # SpecWrapS: missing Init exit 151
tlc -cleanup -noGenerateSpecTE -config SP_ActDirect.cfg MainSP.tla  # Violates ActDirect: exit 13
tlc -cleanup -noGenerateSpecTE -config SP_ActWrap.cfg MainSP.tla    # ActWrap: crashes exit 255
```

## Expected vs Actual

`M!SpecWrapWF`, `M!SWrap`, and `M!PActWrap` expand identically to `M!SpecDirectWF`, `M!S(1)`, and `M!PAct(2)`.
- **`MainSP.cfg` (`SpecWrapWF`):** Exits **`255`** (`RuntimeException: The action formula A appearing in a WF_v(A) or SF_v(A) operator does not specify the primed value of the variable v`), whereas `SP_DirectWF` exits `0`.
- **`SP_WrapS`:** Exits **`151`** (`The configuration file did not specify the initial state predicate`), whereas `SP_DirectS` checks `PropLive` (`exit 13`).
- **`SP_ActWrap`:** Exits **`255`** (`Temporal formulas containing actions must be of forms <>[]A or []<>A`), whereas `SP_ActDirect` checks `ActDirect` (`exit 13`).

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/impl/SpecProcessor.java`:1160 (`processConfigSpec`) and line 1493 (`processConfigProps`), parameterized operator expansion requires `&& subs.isEmpty()` (even noted in the comment at lines 1156-1159). When an enclosing `SubstInNode` from `M == INSTANCE SubSP WITH ...` populates `subs`, TLC refuses to expand parameterized definitions and forwards unexpanded nodes to `temporalVec`/`impliedTemporalVec` (lines 1368-1391, 1577-1607).
