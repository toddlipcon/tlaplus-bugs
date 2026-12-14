---- MODULE ParenCaseAssignErr ----
EXTENDS Naturals
VARIABLES x, y, z
Init == x = 0 /\ y = 0 /\ z = 0
Next ==
  \E k \in 1..2 :
    ( /\ x' = k
      /\ CASE k = 1 -> y' = 1
           [] OTHER -> y' = 2
      /\ z' = 99 )
Inv == z \in {0, 99}
====
