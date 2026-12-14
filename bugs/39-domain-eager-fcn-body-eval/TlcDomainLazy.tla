---- MODULE TlcDomainLazy ----
EXTENDS Integers
VARIABLE x
Init == x = 0
Next == (\E a \in DOMAIN [i \in BOOLEAN |-> (CASE i -> 1)] : x' = 1) \/ x' = x
Inv == x = 0
====
