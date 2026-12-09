---- MODULE MainInstLetParamMin2 ----
EXTENDS Integers
VARIABLE x
I == INSTANCE SubVarMin WITH v <- (LET F(a) == a + x IN F(1))
Init == x = 0
Next == x' = x /\ I!Unch
Inv == x = 0
====
