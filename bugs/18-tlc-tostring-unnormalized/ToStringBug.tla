---- MODULE ToStringBug ----
EXTENDS TLC
VARIABLE x
Init == x = 1
Next == UNCHANGED x
Inv1 ==
  LET r1 == [b |-> x, a |-> 2]
      r2 == [a |-> 2, b |-> x]
  IN (r1 = r2) /\ (ToString(r1) = ToString(r2))
Inv2 ==
  LET r1 == [b |-> x, a |-> 2]
      r2 == [a |-> 2, b |-> x]
  IN (ToString(r1) = ToString(r2)) /\ (r1 = r2)
====
