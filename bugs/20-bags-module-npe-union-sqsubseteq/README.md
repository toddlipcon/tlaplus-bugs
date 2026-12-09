# 20: `Bags.java` override bugs (`BagIn`/`CopiesIn` NPE, `BagUnion` singleton bypass, `\sqsubseteq` domain & overflow)

- **Category:** Standard Module Bug (Unhandled NPE + Wrong Evaluation vs `Bags.tla`)

## Summary

`Bags.java` overrides contain multiple bugs relative to `Bags.tla`:
1. `CopiesIn(1, "not_a_fcn")` and `BagIn(1, "not_a_fcn")` crash with an unhandled `NullPointerException`.
2. `BagUnion({"abc"})` skips bag validation on singletons and returns the raw string `"abc"` (whereas `Bags.tla`:78 fails on `DOMAIN "abc"` and `BagUnion({"abc", "def"})` fails with `TLC_MODULE_BAG_UNION1`).
3. `\sqsubseteq` ignores zero/negative counts when checking domains (`[z \in {1} |-> 0] \sqsubseteq EmptyBag` returns `TRUE`), overflows 32-bit signed ints (`2147483647 - (-1)` wraps to `-2147483648`, returning `TRUE`), and `BagIn(1, [z \in {1} |-> 0])` contradicts `1 \in BagToSet([z \in {1} |-> 0])`.

## Reproduction

```bash
tlc -cleanup -noGenerateSpecTE BagsNPE.tla
tlc -cleanup -noGenerateSpecTE BagsUnionBug.tla
tlc -cleanup -noGenerateSpecTE -config BagsSqSub_InvZero.cfg BagsSqSub.tla
tlc -cleanup -noGenerateSpecTE -config BagsSqSub_InvOverflow.cfg BagsSqSub.tla
tlc -cleanup -noGenerateSpecTE -config BagsSqSub_InvBagIn.cfg BagsSqSub.tla
```

## Expected vs Actual

- **`BagsNPE.tla`:** Exits **`75`** with an unhandled `NullPointerException: Cannot read field "values" because "fcn" is null`.
- **`BagsUnionBug.tla`:** Exits **`0`** with `x = "abc"` instead of rejecting non-bag `"abc"`.
- **`BagsSqSub.tla` (`InvZero`, `InvOverflow`, `InvBagIn`):** All three violate `Bags.tla`:36, 81-87 and exit **`151`** (`The invariant of ... is equal to FALSE`).

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/module/Bags.java`:
- `BagIn` (lines 120-121) and `CopiesIn` (lines 140-141) dereference `fcn.values` without checking `fcn == null` after `toFcnRcd(b)`.
- `BagUnion` (lines 281-283) short-circuits `if (sz == 1) { return elems.elementAt(0); }` without validating that the element is a bag.
- `SqSubseteq` (lines 358-373) skips the domain subset check when `v1 <= 0` and computes `v1 -= v2` (line 366) in signed 32-bit `int`, while `BagIn` (line 129) checks `val > 0` whereas `BagToSet` (line 448) returns `fcn.getDomain()`.
