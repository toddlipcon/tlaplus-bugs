---- MODULE TlcRecDisjNoShortCircuit ----
EXTENDS Integers
RECURSIVE AllPos(_)
AllPos(S) == S = {} \/ (LET e == CHOOSE y \in S : TRUE IN e > 0 /\ AllPos(S \ {e}))
VARIABLE x
Init == x = 0
Next == (x < 2 /\ AllPos({1}) /\ x' = x + 1) \/ x' = x
Inv == x >= 0
====
