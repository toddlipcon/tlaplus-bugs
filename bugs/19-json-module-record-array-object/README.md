# 19: `Json` module override bugs (unnormalized records, 0-indexed tuple keys, object/array mismatch)

- **Category:** Standard Module Bug (Non-Extensionality, 0-Indexed Tuple Keys, and Runtime Crash)

## Summary

The `Json` module overrides violate value extensionality (`v1 = v2 => op(v1) = op(v2)`) and return mismatched JSON types:
1. `ToJson` serializes `RecordValue` without `normalize()`, making equal records produce different JSON strings.
2. `ToJsonObject` emits 0-based keys (`{"0":1,"1":2}`) for `<<1, 2>>`, yet emits a JSON array (`[1,2]`) for the mathematically equal function `[i \in 1..2 |-> i]`.
3. `ToJsonArray` emits a JSON object (`{"a":1}`) for `[z \in {"a"} |-> 1]`, yet throws `IOException` (`unsupported value type RecordValue`) for the equal record `[a |-> 1]`.

## Reproduction

```bash
tlc -cleanup -noGenerateSpecTE JsonBug.tla
tlc -cleanup -noGenerateSpecTE -config JsonBug_InvObj.cfg JsonBug.tla
tlc -cleanup -noGenerateSpecTE -config JsonBug_InvArr.cfg JsonBug.tla
tlc -cleanup -noGenerateSpecTE -config JsonBug_InvArrRec.cfg JsonBug.tla
```

## Expected vs Actual

- **`InvRec`:** Exits **`12`** (`Invariant InvRec is violated`): `[b |-> 1, a |-> 2]` serializes as `"{\"b\":1,\"a\":2}"` while `[a |-> 2, b |-> 1]` serializes as `"{\"a\":2,\"b\":1}"`.
- **`InvObj`:** Exits **`151`** (`The invariant of InvObj is equal to FALSE`): `ToJsonObject(<<1, 2>>)` returns `"{\"0\":1,\"1\":2}"` while `ToJsonObject([i \in 1..2 |-> i])` returns `"[1,2]"`.
- **`InvArr`:** Exits **`151`** (`The invariant of InvArr is equal to FALSE`): `ToJsonArray([z \in {"a"} |-> 1])` returns `"{\"a\":1}"` (a JSON object!).
- **`InvArrRec`:** Exits **`75`** with `IOException: Cannot convert value: unsupported value type tlc2.value.impl.RecordValue`.

## Root Cause

In `tlatools/org.lamport.tlatools/src/tlc2/module/Json.java`:
1. `getObjectNode(RecordValue)` (lines 362-369): calls `value.snapshot()` without `normalize()`.
2. `getObjectNode(TupleValue)` (lines 377-383) uses 0-indexed `String.valueOf(i)`, while `getObjectNode(FcnRcdValue)` (lines 337-341) executes `if (isValidSequence(fcn)) return getArrayNode(fcn);`, turning `ToJsonObject` into an array.
3. `getArrayNode(FcnRcdValue)` (lines 427-431) delegates non-sequence functions to `getObjectNode(fcn)`, while `getArrayNode(IValue)` (lines 391-405) rejects `RecordValue`.
