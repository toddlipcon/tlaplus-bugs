# 37: `Sequences.member` (`\in Seq(S)`) throws `EvalException` on non-`1..n` integer-domain functions

- **Category:** Standard-Module & Evaluation Bug (Wrong Runtime Error on Valid `\notin Seq(S)`)

## Summary

In TLA+, `Seq(S) == UNION { [1..n -> S] : n \in Nat }`, so a function with integer domain `0..1` or `{1, 3}` is validly not a member of `Seq({1})`. `Sequences.member` only checks `s.toTuple()` and immediately raises an `EvalException` (`exit 75`), even though `[i \in 0..1 |-> 1] \notin ({1} \X {1})` and `[i \in 0..1 |-> 1] \notin [1..2 -> {1}]` evaluate cleanly to `TRUE` (`exit 0`).

## Reproduction

```bash
tlc -cleanup -noGenerateSpecTE SeqMemFcnMin.tla
```

## Expected vs Actual

- **Expected:** Both `[i \in 0..1 |-> 1] \notin Seq({1})` and `[i \in {1, 3} |-> 1] \notin Seq({1})` evaluate to `TRUE`, so `Inv` holds (`exit 0`).
- **Actual:** TLC crashes with `exit 75` (`Error: Attempted to check if the value: (0 :> 1 @@ 1 :> 1) is an element of Seq({1}).`).

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/module/Sequences.java`:393-402 (`SeqValue.member`), `member(Value s)` calls `TupleValue t = (TupleValue) s.toTuple();` and throws `EC.TLC_MODULE_CHECK_MEMBER_OF` whenever `t == null` — omitting the `toFcnRcd()` fallback that `SetOfTuplesValue.java`:126-146 uses to return `false` for integer-keyed functions whose domain is not `1..n`.
