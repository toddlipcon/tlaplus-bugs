---- MODULE Bug2Guard ----
EXTENDS Integers
VARIABLE x
Init == x = -1
Next == (x % x < 1 /\ x' = 1) \/ UNCHANGED x
Inv == TRUE
====
