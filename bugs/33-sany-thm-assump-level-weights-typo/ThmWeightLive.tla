---- MODULE ThmWeightLive ----
EXTENDS Naturals
VARIABLE x
I(p) == INSTANCE ModThm2 WITH C <- p
Init == x = 0
Next == x' = 1 - x
PropLive == []<>(I(x' = 1)!T)
====
