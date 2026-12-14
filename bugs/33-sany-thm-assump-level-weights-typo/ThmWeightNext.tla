---- MODULE ThmWeightNext ----
EXTENDS Naturals
VARIABLE x
I(p) == INSTANCE ModThm2 WITH C <- p
Init == x = 0
Next == (I(x' = 1)!A)' /\ x' = 1 - x
Inv == x = 0
====
