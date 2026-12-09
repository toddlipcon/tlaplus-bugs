---- MODULE DFIDRec ----
EXTENDS Naturals
VARIABLE x
Init == x = 0
Slow(v) == ~(\E a \in 1..1500 : \E b \in 1..1500 : a + b + v < 0)
Next ==
    \/ (x = 0 /\ x' = 1)
    \/ (x = 1 /\ Slow(x) /\ x' = 2)
    \/ (x = 2 /\ x' = 3)
Inv == x < 3
====
