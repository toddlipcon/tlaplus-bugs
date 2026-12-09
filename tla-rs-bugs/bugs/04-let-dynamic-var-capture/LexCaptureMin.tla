---- MODULE LexCaptureMin ----
EXTENDS Integers
VARIABLE z
Op2(G(_), x) == G(1)
Op1(x) == LET F(y) == x + y IN Op2(F, 99)
Init == z = 0
Next == (z = 0 /\ z' = Op1(10)) \/ UNCHANGED z
Inv == z /= 11
====
