---- MODULE BagsUnionBug ----
EXTENDS Bags
VARIABLE x
Init == x = BagUnion({"abc"})
Next == UNCHANGED x
Inv == x = "abc"
====
