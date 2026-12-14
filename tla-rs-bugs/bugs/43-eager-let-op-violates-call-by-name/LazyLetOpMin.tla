---- MODULE LazyLetOpMin ----
EXTENDS Sequences, Naturals
VARIABLE q
Pick(a, b) == IF Len(q) = 0 THEN a ELSE b
Init == q = <<>>
Next == UNCHANGED q
InvLet == LET hd == Head(q) IN IF Len(q) = 0 THEN TRUE ELSE hd > 0
InvOp == Pick(TRUE, Head(q) > 0)
====
