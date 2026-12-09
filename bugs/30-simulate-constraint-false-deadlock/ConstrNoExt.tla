---- MODULE ConstrNoExt ----
VARIABLE x
Init == x = 0
Next == (x = 0 /\ x' = 1) \/ (x = 1 /\ x' = 2) \/ (x = 2 /\ x' = 2)
StateConstraint == x # 2
ActC == x' # 2
====
