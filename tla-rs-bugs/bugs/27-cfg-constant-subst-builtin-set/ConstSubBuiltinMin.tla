---- MODULE ConstSubBuiltinMin ----
EXTENDS Naturals
CONSTANT S, B, A, C
VARIABLE x
Init == x = C /\ 0 \in S /\ TRUE \in B
Next == UNCHANGED x
Inv == x = 5
====
