# 50: LTL tableau construction explodes past 4096 nodes on nested `[][]` modalities

- **Category:** Wrong Rejection / Liveness Tableau Blowup (`> 4096 tableau nodes`; unique to `tla-rs`)
- **Discovered by:** FuzzTLA metamorphic temporal fuzzing campaign

## Summary

In LTL, `[][]P` is idempotent with `[]P`, and `<>([][]P \/ [][]Q)` simplifies to `<>[]P \/ <>[]Q`. Because `tla-rs` neither simplifies idempotent nested temporal modalities (`[][]`, `<><>`, `[]<>[]`, `<>[]<>`) before tableau expansion nor deduplicates redundant temporal subformulas, checking a 2-state spec against a small conjunction/disjunction of `[][]` atoms (`NestedBoxTableau.tla`) blows past the 4096-node tableau limit and fails (`exit 1`), whereas TLC simplifies the property to 2 satisfiability branches and finishes in `< 0.1s`.

*(Note: on upstream `main @ c58cb4fb`, where PR `#431` added TLA+ label syntax, wrapping the exact same atom in distinct labels `(l1 :: 1) * step >= 1` .. `(l7 :: 1) * step >= 1` triggers the same `> 4096` explosion even when all 7 predicates are semantically identical.)*

## Reproduction

```bash
tla NestedBoxTableau.tla --config NestedBoxTableau.cfg --check-liveness
```

## Expected vs Actual

- **Expected (TLC):** Completes in `00s` (2 satisfiability branches, 2 distinct states) and reports `Temporal property Prop was violated` at state 0 (`step = 0`).
- **Actual (`tla-rs` `v0.24.11`, `v0.24.12`, and `main @ c58cb4fb`):** Fails with **`exit 1`** (`error: PROPERTY 'Prop': the temporal formula needs more than 4096 tableau nodes`).

## Root Cause

In `src/ltl.rs` and `src/tableau.rs` (`build`): `Ltl` formulas are expanded directly into Gerth-Peled-Vardi-Wolper tableau nodes without first simplifying idempotent nested modalities (`[][]P -> []P`, `<><>P -> <>P`) or stripping pure labels when interning temporal atoms, causing exponential branching across nested `Always(Always(...))` subformulas.

## Upstream Fix & Rollout Status

- **Upstream `fabracht/tla-rs` (`v0.24.12` released & `main @ c58cb4fb`):** **Unfixed** (reproduces on `v0.24.11`, `v0.24.12`, and `main @ c58cb4fb`).
- **Local fuzzing fork:** Fixed in commit `b070151`.
