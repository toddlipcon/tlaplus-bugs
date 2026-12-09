---- MODULE Min16 ----
EXTENDS Naturals
VARIABLE x
Init == x = 2
Next == UNCHANGED x
PropFN == <>([[y \in Nat |-> TRUE] EXCEPT ![2] = FALSE][2])
PropFP == <>([[y \in Nat |-> FALSE] EXCEPT ![2] = TRUE][2])
PropCrash == <>([y \in Nat |-> x = y][2])
====
