---- MODULE ParenCaseNextFP ----
VARIABLES x, y
Init == x = 0 /\ y = 0
Next ==
  ( /\ x' = 1
    /\ CASE x = 0 -> y' = 1
         [] OTHER -> y' = 2
    /\ y' = 2 )
Inv == y /= 1
====
