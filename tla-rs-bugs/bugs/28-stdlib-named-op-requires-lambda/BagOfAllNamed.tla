---- MODULE BagOfAllNamed ----
EXTENDS Integers, Bags
VARIABLE x
Inc(z) == z + 1
Init == x = BagOfAll(Inc, SetToBag({1}))
Next == UNCHANGED x
Inv == x = SetToBag({2})
====
