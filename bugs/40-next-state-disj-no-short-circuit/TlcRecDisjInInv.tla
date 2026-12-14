---- MODULE TlcRecDisjInInv ----
EXTENDS Integers
RECURSIVE AllPos(_)
AllPos(S) == S = {} \/ (LET e == CHOOSE y \in S : TRUE IN e > 0 /\ AllPos(S \ {e}))
VARIABLE x
Init == x = 0
Next == x' = x
Inv == AllPos({1})
====
