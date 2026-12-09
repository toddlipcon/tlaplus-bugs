---- MODULE Bug1Enabled ----
VARIABLE x
Init == x = 0
Next == UNCHANGED x
Inv == ~ENABLED ([[i \in {1} |-> TRUE] EXCEPT ![1] = FALSE][1] /\ x' = 1)
====
