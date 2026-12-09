---- MODULE OuterP ----
EXTENDS Integers
VARIABLE x, k
M == INSTANCE InnerP WITH x <- x
Init == x = 0 /\ k = 2
Next == (x = 0 /\ x' = 1 /\ k' = 2 /\ M!Helper = {1}) \/ UNCHANGED <<x, k>>
Inv == x = 0
====
