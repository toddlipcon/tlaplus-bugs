---- MODULE EmptyBagCrash ----
EXTENDS Bags, TLC
VARIABLE x
F(k) == "a"
Init == x = BagOfAll(F, EmptyBag)
Next == UNCHANGED x
Inv == x = EmptyBag
====
