---- MODULE CdotEnMin ----
EXTENDS Naturals
VARIABLE x, y
Init == x = 0 /\ y = 0
A == x' = 1 /\ y' = 0
B == y' = x + 10 /\ x' = 2
Next == UNCHANGED <<x, y>>
InvEnBase == ENABLED (A \cdot B)
InvEnLHS  == ENABLED ((A \cdot B) /\ (x' = 2))
InvEnRHS  == ENABLED ((x' = 2) /\ (A \cdot B))
====
