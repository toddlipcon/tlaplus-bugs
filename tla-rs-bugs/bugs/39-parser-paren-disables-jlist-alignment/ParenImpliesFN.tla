---- MODULE ParenImpliesFN ----
VARIABLE x
Init == x = 0
Next == UNCHANGED x
Inv ==
  ( /\ x = 0
    /\ x = 1 => TRUE
    /\ x = 99 )
====
