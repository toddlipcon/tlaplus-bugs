---- MODULE OuterM ----
EXTENDS Naturals, Bags, TLC
VARIABLE x
ConstOne(k) == 1
M == INSTANCE InnerM WITH F <- ConstOne
Init == M!Init
Next == M!Next
Inv == M!Inv
====
