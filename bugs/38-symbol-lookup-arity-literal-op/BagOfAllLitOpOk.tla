---- MODULE BagOfAllLitOpOk ----
EXTENDS Naturals, Bags, TLC
VARIABLE x
F(k) == 0 + 1
Init == x = BagOfAll(F, ("a" :> 2 @@ "b" :> 3))
Next == UNCHANGED x
Inv == x = (1 :> 5)
====
