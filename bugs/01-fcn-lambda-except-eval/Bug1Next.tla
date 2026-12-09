---- MODULE Bug1Next ----
VARIABLE x
Init == x = 0
Next == ([[i \in {1} |-> FALSE] EXCEPT ![1] = TRUE][1] /\ x' = 1) \/ UNCHANGED x
Inv == x = 0
====
