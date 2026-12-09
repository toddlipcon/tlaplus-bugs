---- MODULE Bug1Init ----
EXTENDS Naturals
VARIABLE x
Init == [[i \in Nat |-> TRUE] EXCEPT ![1] = FALSE][1] /\ x = 0
Next == UNCHANGED x
Inv == x # 0
====
