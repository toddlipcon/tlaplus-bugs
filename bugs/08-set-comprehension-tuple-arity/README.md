# 08: Unchecked tuple cast and missing arity check in `{<<x, y>> \in S : P}` and `ContextEnumerator`

- **Category:** TLC Soundness Bug (Wrong Set-Comprehension Evaluation & Unhandled Runtime Crashes)

## Summary

When evaluating set comprehensions `{<<a, b>> \in S : P}` over a `Reducible` set `S`, `Tool.java` casts elements directly to `TupleValue` without calling `.toTuple()` and without checking tuple arity (`tuple.length == bvars.length`). As a result, a 3-tuple `<<1, 2, 3>>` matches `<<a, b>>` (silently dropping `3` and returning `{<<1, 2, 3>>}`!), `[i \in 1..2 |-> i * 10]` crashes with `ClassCastException` (whereas non-reducible sets and `[<<a, b>> \in ... |-> ...]` accept it), short tuples crash with `ArrayIndexOutOfBoundsException`, and `ContextEnumerator` rejects valid tuple functions in `\A <<a, b>> \in ...`.

## Reproduction

```bash
tlc -cleanup -noGenerateSpecTE TupleBug.tla
tlc -cleanup -noGenerateSpecTE -config TupleBug_InvMismatch.cfg TupleBug.tla
tlc -cleanup -noGenerateSpecTE -config TupleBug_InvFcnCast.cfg TupleBug.tla
tlc -cleanup -noGenerateSpecTE -config TupleBug_InvShort.cfg TupleBug.tla
tlc -cleanup -noGenerateSpecTE -config TupleBug_InvForallFcn.cfg TupleBug.tla
```

## Expected vs Actual

- **`TupleBug.cfg` (`InvArity`):** `{<<a, b>> \in {<<1, 2, 3>>} : a + b = 3} = {<<1, 2, 3>>}` exits **`0`** (`No error has been found`): TLC binds `a=1, b=2`, drops `3`, and retains `<<1, 2, 3>>` in a 2-tuple comprehension!
- **`InvMismatch`:** Even though `S1 = S2`, comparing `{<<a, b>> \in S1 : ...}` against `{<<a, b>> \in S2 : ...}` exits **`75`** (`Attempted to check if the value: <<1, 2, 3>> is an element of a set of 2-tuples.`), because `S2` takes the `SetPredValue` path which checks arity.
- **`InvFcnCast`:** Exits **`75`** with `ClassCastException: FcnRcdValue cannot be cast to TupleValue` (whereas `[i \in 1..2 |-> i * 10] = <<10, 20>>`).
- **`InvShort`:** Exits **`75`** with `ArrayIndexOutOfBoundsException: Index 1 out of bounds for length 1`.
- **`InvForallFcn`:** Exits **`75`** (`Argument mismatch in operator application`), even though `[<<a, b>> \in {[i \in 1..2 |-> i * 10]} |-> a + b]` works.

## Root Cause

1. `tlatools/org.lamport.tlatools/src/tlc2/tool/impl/Tool.java`:2480-2496 (`OPCODE_sso`, `inVal instanceof Reducible` branch): blindly casts `((TupleValue)elem).elems` without calling `elem.toTuple()` and indexes `tuple[0..bvars.length-1]` without checking `tuple.length == bvars.length` (unlike `SetPredValue.java`:121-131, 388-399).
2. `tlatools/org.lamport.tlatools/src/tlc2/tool/impl/ContextEnumerator.java`:50: checks `if (!(argVal instanceof TupleValue))` instead of `argVal.toTuple()` before rejecting with `EC.TLC_ARGUMENT_MISMATCH`.

## Upstream Fix & Rollout Status

- **Status:** Unfixed on upstream `tlaplus/tlaplus` `master` (`5b5eae3b`, 2026-12-13: 5/5 checks still reproduce), `v1.8.0` prerelease / `rolling`, `v1.7.4`, and baseline `40a7882d`. Partial unmerged PR `#1543` (opened 2026-12-10) fixes `{<<a, b>> \in S : P}` tuple filtering in `Tool.java:2486`.
