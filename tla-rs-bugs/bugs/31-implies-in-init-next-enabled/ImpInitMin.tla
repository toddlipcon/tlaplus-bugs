---- MODULE ImpInitMin ----
EXTENDS Integers
VARIABLES x, y
Init == y = 0 /\ (y = 0 => x = 1)
Next == UNCHANGED <<x, y>>
Inv == x # 1
====
