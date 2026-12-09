---- MODULE JsonBug ----
EXTENDS Json, Integers
VARIABLE x
Init == x = 1
Next == UNCHANGED x
InvRec == ToJson([b |-> x, a |-> 2]) = ToJson([a |-> 2, b |-> x])
InvObj == ToJsonObject(<<1, 2>>) = ToJsonObject([i \in 1..2 |-> i])
InvArr == ToJsonArray([z \in {"a"} |-> 1]) # "{\"a\":1}"
InvArrRec == ToJsonArray([a |-> 1]) # "x"
====
