---- MODULE ParenIfFN ----
VARIABLE x
Init == x = 0
Next == UNCHANGED x
Inv ==
  ( /\ x = 0
    /\ IF x = 0 THEN TRUE ELSE TRUE
    /\ x = 99 )
====
