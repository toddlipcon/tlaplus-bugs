---- MODULE ParamInstNestedMin ----
VARIABLE x
P(k) == INSTANCE OuterMod WITH K <- k
Init == x = P(3)!Val
Next == UNCHANGED x
Inv == x = 3
====
