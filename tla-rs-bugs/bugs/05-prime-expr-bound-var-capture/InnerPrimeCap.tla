---- MODULE InnerPrimeCap ----
VARIABLE y
Op(p) == p'
Check == Op(\E x \in {5} : x = 5) /\ y' = 1
====
