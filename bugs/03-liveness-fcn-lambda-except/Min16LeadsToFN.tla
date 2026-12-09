---- MODULE Min16LeadsToFN ----
EXTENDS Naturals
VARIABLE x
Init == x = 0
Next == x' = 1 - x
Spec == Init /\ [][Next]_x /\ WF_x(Next)
PropLeadsTo == (x = 1) ~> [[y \in Nat |-> TRUE] EXCEPT ![2] = FALSE][2]
====
