---- MODULE ParenOrFN ----
VARIABLE x
Init == x = 0
Next == UNCHANGED x
Inv ==
  ( /\ x = 0
    /\ \/ x = 0
       \/ x = 1
    /\ x = 99 )
====
