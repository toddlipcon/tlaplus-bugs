# 35: `Tool.getSymmetryPerms` unchecked `(OpApplNode)` cast crashes with `ClassCastException`

- **Category:** TLC Internal Crash (`exit 255` `ClassCastException`)

## Summary

`Tool.getSymmetryPerms` blindly casts `opDef.getBody()` to `OpApplNode`. Whenever the `SYMMETRY` operator's body is wrapped in an unnamed `INSTANCE` (`SubstInNode`), a `LET ... IN` block (`LetInNode`), or a label `L1 :: ...` (`LabelNode`), TLC crashes with an unhandled `ClassCastException` (`exit 255`).

## Reproduction

```bash
tlc -cleanup -noGenerateSpecTE SymInst.tla
tlc -cleanup -noGenerateSpecTE SymLet.tla
tlc -cleanup -noGenerateSpecTE SymLabel.tla
```

## Expected vs Actual

- **Expected:** Valid `SYMMETRY` definitions using `INSTANCE`, `LET`, or labels evaluate to `Permutations(Nodes)` and check the spec cleanly (`exit 0`).
- **Actual:** All three crash with `exit 255` (`ClassCastException: class tla2sany.semantic.{SubstInNode,LetInNode,LabelNode} cannot be cast to class tla2sany.semantic.OpApplNode`).

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/impl/Tool.java`:3861 (`getSymmetryPerms`):
```java
final ExprOrOpArgNode[] argNodes = ((OpApplNode)opDef.getBody()).getArgs();
```
performs an unchecked cast without unwrapping `SubstInNode`, `LetInNode`, or `LabelNode` (or handling non-`OpApplNode` bodies gracefully).
