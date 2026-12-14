---- MODULE ModMulPrec ----
EXTENDS Integers
VARIABLE x
Init == x = (5 % 2 * 2)
Next == UNCHANGED x
Inv == x = 1
InvFN == x # 1
====
