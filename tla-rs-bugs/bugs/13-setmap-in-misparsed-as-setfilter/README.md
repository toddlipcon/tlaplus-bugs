# 13: Set map `{(k \in S) : k \in T}` misparsed as `SetFilter`, causing `exit 0` false negative

- **Category:** Soundness Bug (Parser Ambiguity -> False Negative & Wrong Evaluation; unique to `tla-rs`)

## Summary

The set-map expression `{(k \in {1, 2}) : k \in {1, 3}}` maps `k \in {1, 3}` via boolean expression `(k \in {1, 2})` and evaluates to `{TRUE, FALSE}`. Because `tla-rs` strips grouping parentheses before checking `first : ...`, it misparses the expression as a set filter `{k \in {1, 2} : k \in {1, 3}} = {1}`, failing valid invariant `Inv_Ok` (`exit 1`) and silently passing false invariant `Inv_FN` (`exit 0`).

## Reproduction

```bash
tla SetMapInMin.tla --config SetMapInMin_FN.cfg   # False negative: exits 0!
tla SetMapInMin.tla --config SetMapInMin_Ok.cfg   # False positive: exits 1!
```

## Expected vs Actual

- **Expected (TLC):** `Inv_FN` fails (`exit 151`: `Inv_FN is equal to FALSE`); `Inv_Ok` passes (`exit 0`).
- **Actual (`tla-rs`):** `SetMapInMin_FN.cfg` silently exits **`0`** (`Model checking complete. No errors found.`); `SetMapInMin_Ok.cfg` exits **`1`** (`Invariant 0 (Inv_Ok) violated!`).

## Root Cause

In `src/parser/primary.rs`:352-394 (`parse_set_or_fn`), grouping parentheses around `(k \in {1, 2})` are stripped when parsing `first`. After `Token::Colon`, lines 379-380 match `if let Expr::In(var_expr, domain) = &first && let Some(binder) = extract_binder(var_expr)` and return `Expr::SetFilter` without tracking whether `first` was parenthesized or whether the RHS is a `k \in T` set-map binder.
