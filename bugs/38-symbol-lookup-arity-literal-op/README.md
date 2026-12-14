# 38: `SymbolNodeValueLookupProvider.lookup` ignores arity on `body.getToolObject`, breaking parameterized literal-body operators

- **Category:** Evaluation & Higher-Order Operator Lookup Bug (`exit 75`)

## Summary

`SpecProcessor` attaches cached literal values (`IntValue`, `StringValue`) to `NumeralNode` and `StringNode` AST bodies via `setToolObject`. When evaluating a higher-order operator argument (`BagOfAll(F, B)`), `SymbolNodeValueLookupProvider.lookup` inspects `((OpDefNode) opNode).getBody().getToolObject(forToolId)` **without checking `getArity() == 0`**. As a result, any 1-arg literal-body operator such as `F(k) == 1` or `F(k) == "a"` (including via `INSTANCE WITH`) resolves to `1` or `"a"` instead of an operator, crashing `BagOfAll` (`exit 75`), whereas `F(k) == 0 + 1` works (`exit 0`).

## Reproduction

```bash
# Crashes TLC exit 75 ("should be an operator, but instead it is: 1"):
tlc -cleanup -noGenerateSpecTE BagOfAllLitOp.tla

# Crashes TLC exit 75 even on EmptyBag with F(k) == "a":
tlc -cleanup -noGenerateSpecTE -config BagOfAllLitOp.cfg EmptyBagCrash.tla

# Crashes TLC exit 75 via INSTANCE InnerM WITH F <- ConstOne:
tlc -cleanup -noGenerateSpecTE -config BagOfAllLitOp.cfg OuterM.tla

# Control with non-literal body F(k) == 0 + 1 (passes exit 0):
tlc -cleanup -noGenerateSpecTE BagOfAllLitOpOk.tla
```

## Expected vs Actual

- **Expected:** `F(k) == 1` and `F(k) == "a"` are valid 1-arg operators, so `BagOfAll(F, ("a" :> 2 @@ "b" :> 3)) = (1 :> 5)` and `BagOfAll(F, EmptyBag) = EmptyBag` both pass (`exit 0`).
- **Actual:** TLC crashes with `exit 75` (`Error: The first argument of BagOfAll should be an operator, but instead it is: 1` / `"a"`).

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/tool/impl/SpecProcessor.java`:2050-2073 and `tlatools/org.lamport.tlatools/src/tlc2/tool/impl/SymbolNodeValueLookupProvider.java`:99-117 (`lookup`):
- `SpecProcessor` caches `Value` objects onto literal AST nodes via `expr1.setToolObject(toolId, val)`.
- When `Tool.evalImplOpArgKind` (`Tool.java`:1888-1895) looks up an `OpDefNode` passed as an `OpArgNode`, `SymbolNodeValueLookupProvider.lookup` returns `((OpDefNode) opNode).getBody().getToolObject(forToolId)` whenever non-null, without verifying `((OpDefNode) opNode).getArity() == 0`.
