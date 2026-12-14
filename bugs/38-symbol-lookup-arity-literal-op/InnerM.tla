---- MODULE InnerM ----
EXTENDS Naturals, Bags, TLC
CONSTANTS F(_)
VARIABLE x
Init == x = BagOfAll(F, ("a" :> 2 @@ "b" :> 3))
Next == UNCHANGED x
Inv == x = (1 :> 5)
====
