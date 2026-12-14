---- MODULE Bug9InitOrShortCircuit ----
EXTENDS Integers
VARIABLE x
Init == x = 0 /\ (TRUE \/ [a \in {1} |-> TRUE][2])
Next == x' = x
Inv == x = 0
====
