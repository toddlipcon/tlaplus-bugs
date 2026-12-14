---- MODULE Bug2NegMod ----
EXTENDS Integers
VARIABLE x
Init == x = -1
Next == x' = (x % x)
Inv == TRUE
====
