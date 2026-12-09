---- MODULE FlatFcnPrimeAll ----
EXTENDS Naturals
VARIABLE x, y
Init == x = 0 /\ y = 0

NextFN == (x = 0 /\ x' = 1 /\ ([i \in {1} |-> i = x])'[1] /\ y' = 1) \/ UNCHANGED <<x, y>>
NextEnFN == (ENABLED (x' = 1 /\ ([i \in {1} |-> i = x])'[1]) /\ y' = 1 /\ UNCHANGED x) \/ UNCHANGED <<x, y>>
NextFP == (x = 0 /\ x' = 1 /\ ([i \in {1} |-> x = 0])'[1] /\ y' = 1) \/ UNCHANGED <<x, y>>

Inv == y = 0
====
