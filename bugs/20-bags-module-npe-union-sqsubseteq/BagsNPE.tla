---- MODULE BagsNPE ----
EXTENDS Bags
VARIABLE x
Init == x = CopiesIn(1, "not_a_fcn")
Next == UNCHANGED x
====
