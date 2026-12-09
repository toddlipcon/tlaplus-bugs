---- MODULE NatDivSimple ----
EXTENDS Naturals
VARIABLE x
A == 0 - 1
B == 2
Init == x = A \div B
Next == UNCHANGED x
InvAxiom == A = B * (A \div B) + (A % B)
====
