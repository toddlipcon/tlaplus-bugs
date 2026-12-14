# 41: `SymmetryConfig::canonicalize` uses greedy first-seen renaming, missing symmetric orbits (`~3x` blowup)

- **Category:** Symmetry Canonicalization Defect (Missed Orbit Reduction; unique to `tla-rs`, distinct from `19`)

## Summary

`SymmetryConfig::canonicalize_for_set` traverses a state `Value` in `BTreeMap`/`BTreeSet` `Ord` order and assigns canonical model-value names greedily by first appearance. When compound keys or set elements (multi-argument functions, sets of tuples, nested functions, or sets of records) place symmetric model values in keys whose sorted order precedes the distinguishing values — e.g. `<<a, a>>`, `<<a, b>>`, `<<b, a>>`, `<<b, b>>` — `<<a, a>>` always locks `a -> a, b -> b` for both `x = (<<a, b>> :> TRUE @@ <<b, a>> :> FALSE)` and its `a <-> b` symmetric image, failing to collapse isomorphic states.

## Reproduction

```bash
tla SymCanonicalMin.tla --config SymCanonicalMin.cfg
tla SymCanonical3Min.tla --config SymCanonical3Min.cfg
```

## Expected vs Actual

- **Expected (TLC):**
  - `SymCanonicalMin` (`M = {a, b}`): `3` distinct states (`exit 0`).
  - `SymCanonical3Min` (`M = {a, b, c}`, 3-vertex unlabeled directed graphs with self-loops, Burnside orbit count `104`): `104` distinct states (`exit 0`).
- **Actual (`tla-rs`):**
  - `SymCanonicalMin`: explores **`4`** distinct states (`exit 0`).
  - `SymCanonical3Min`: explores **`314`** distinct states (`exit 0`, ~3x blowup).

## Root Cause

In `src/symmetry.rs`:100-172 (`canonicalize_for_set` / `collect_elements_in_order`), canonicalization makes a single greedy first-appearance pass instead of computing the lexicographically minimal representative over permutations (or refining ties across compound values).
