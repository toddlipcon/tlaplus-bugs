---- MODULE DirectHOParamLetFN ----
EXTENDS Naturals
VARIABLE x
Op(F(_)) == LET G(b) == F(1) + b IN G(10)
Init == x = IF \E b \in {1} : Op(LAMBDA z : z + b) = 12 THEN 1 ELSE 0
Next == UNCHANGED x
Inv == x = 0
====
