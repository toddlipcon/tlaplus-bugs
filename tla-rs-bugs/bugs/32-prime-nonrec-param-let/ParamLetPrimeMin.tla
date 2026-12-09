---- MODULE ParamLetPrimeMin ----
EXTENDS Integers
VARIABLE x
Init == x = 0
Next == x' \in {1, 2} /\ (LET F(a) == a + x IN F(1))' = 2
Inv == x = 0
====
