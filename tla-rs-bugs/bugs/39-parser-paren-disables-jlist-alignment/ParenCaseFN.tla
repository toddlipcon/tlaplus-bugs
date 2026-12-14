---- MODULE ParenCaseFN ----
VARIABLE x
Init == x = 0
Next == UNCHANGED x
Inv ==
  ( /\ x = 0
    /\ CASE x = 0 -> TRUE
         [] OTHER -> TRUE
    /\ x = 99 )
====
