# 01: Tuple binder destructuring omits arity and tuple-type checks

- **Category:** Soundness Bug (Evaluation Soundness / Missing Runtime Type & Arity Check; broader than TLC bug `08`)

## Summary

Destructuring binders `<<a, b>> \in S` in set maps, quantifiers, `CHOOSE`, and function constructors require elements of `S` to be 2-tuples. `tla-rs` desugars tuple binders without checking tuple-ness or arity, silently dropping trailing elements of `<<1, 2, 3>>` and indexing non-tuple function `F` (`InvNonTuple`) with integer keys `1, 2` instead of rejecting them.

## Reproduction

```bash
tla TupleArityMin.tla --config TupleArityMin.cfg
```

## Expected vs Actual

- **Expected (TLC):** `<<1, 2, 3>>` has arity 3 (not 2) and `F` is not a 2-tuple, so TLC rejects the tuple pattern mismatch (`exit 75`).
- **Actual (`tla-rs`):** Exits **`0`** (`Model checking complete. No errors found.`, `Reachable states: 1`), silently evaluating all 6 invariants (`InvMap`, `InvForall`, `InvExists`, `InvChoose`, `InvFn`, `InvNonTuple`) as `TRUE`.

## Root Cause

In `src/parser/primary.rs`:67-87 (`wrap_tuple_lets`), tuple destructuring desugars purely into nested `Expr::Let` bindings using `Expr::TupleAccess(..., i)` without checking `Len(t) = k` or tuple type. Additionally, `Expr::TupleAccess` (`src/eval/core.rs`:1110-1123) indexes arbitrary `Value::Fn` values, allowing `InvNonTuple` to succeed. (Related to TLC bug `08`, with broader scope across all tuple-pattern constructs in `tla-rs`.)
