---- MODULE InnerP ----
EXTENDS Integers
VARIABLE x
Op(p) == p'
Helper == Op({k \in 1..2 : k = x})
====
