# 22: Priming a recursive `LET` function primes self-calls into `F'`, dropping primed variables

- **Category:** Wrong Rejection / Parser & Evaluation Error (unique to `tla-rs`)

## Summary

In `(LET F[i \in 0..1] == IF i = 0 THEN x ELSE F[0] IN F[1])'`, priming distributes `'` only to free state variables (`x'`), keeping `F` bound (`F[0]`, not `F'[0]`). Because `prime_distribute` primes `F`'s definition before adding `F` to `bound`, `F[0]` is rewritten to `F'[0]`, which strips `x'` from the environment and fails with `undefined variable 'x''`.

## Reproduction

```bash
tla PrimeLetRecMin.tla --config PrimeLetRecMin.cfg
```

## Expected vs Actual

- **Expected (TLC):** Transitions `x = 0 -> x = 1` and violates `Inv == x = 0` (`exit 12`).
- **Actual (`tla-rs`):** Exits **`1`** (`error: undefined variable 'x''`, `error occurred while evaluating Next`).

## Root Cause

In `src/parser/expr.rs`:1094-1099 (`prime_distribute`), `Let(n, binding, body)` primes `binding` before `bound.push(n.clone())`, turning the recursive self-call `F[0]` into `Expr::Prime("F")` (`F'`). At runtime, `in_next_state("F", ...)` (`src/eval/core.rs`:125-175) removes `x'` from `env` while evaluating `F`'s body, causing `x'` to fail.
