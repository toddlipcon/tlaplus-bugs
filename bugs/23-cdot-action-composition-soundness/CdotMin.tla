---- MODULE CdotMin ----
EXTENDS Naturals
VARIABLE x, y
Init == x = 0 /\ y = 0
A == x' \in {1, 2} /\ y' = 0
B == y' = x + 10 /\ x' = 2

NextBase == A \cdot B
NextLHS  == (A \cdot B) /\ (x' = 2)
NextRHS  == (x' = 2) /\ (A \cdot B)

Inv == ~(x = 2 /\ y = 11)
====
