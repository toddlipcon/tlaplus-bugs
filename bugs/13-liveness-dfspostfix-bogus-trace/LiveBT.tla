---- MODULE LiveBT ----
EXTENDS Naturals
VARIABLE x
Init == x = 0
Next ==
    \/ (x = 0 /\ x' \in {1, 2, 3})
    \/ (x = 3 /\ x' = 0)
    \/ (x = 1 /\ x' = 2)
    \/ (x = 2 /\ x' = 0)
    \/ (x = 2 /\ x' = 1)
A == (x = 1 /\ x' = 2)
C == (x = 0 /\ x' = 1)
Prop == ([]<><<A>>_x) => ([]<><<C>>_x)
====
