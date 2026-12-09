---- MODULE NatDivBug ----
EXTENDS Naturals
VARIABLE x
A == 0 - 1
B == 2
C == 0 - 2147483647 - 1
D == 0 - 1
Init == x = <<A \div B, 1 \div (0 - 2), C \div D>>
Next == UNCHANGED x
InvAxiom == A = B * (A \div B) + (A % B)
InvOverflow == x[3] = C
====
