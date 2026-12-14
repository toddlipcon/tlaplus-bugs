---- MODULE DomainLazyNat ----
EXTENDS Integers
VARIABLE x
Init == x = 0
Next == (1 \in DOMAIN [i \in Nat |-> (CASE i = 1 -> 1)] /\ x' = 1) \/ x' = x
Inv == x = 0
====
