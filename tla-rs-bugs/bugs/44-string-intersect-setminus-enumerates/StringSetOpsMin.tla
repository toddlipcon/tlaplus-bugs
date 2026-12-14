---- MODULE StringSetOpsMin ----
VARIABLE x
Init == x = ({"a"} \cap STRING)
Next == x' = ({"a"} \ STRING)
Inv == x = {"a"} \/ x = {}
====
