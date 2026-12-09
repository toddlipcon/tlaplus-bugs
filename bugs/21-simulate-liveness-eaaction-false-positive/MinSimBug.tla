---- MODULE MinSimBug ----
VARIABLE x
Init == x = 0
Next ==
  \/ (x = 0 /\ x' = 1)
  \/ (x = 1 /\ x' = 2)
  \/ (x = 2 /\ x' = 0)
  \/ (x = 0 /\ x' = 2)
A == (x = 0 /\ x' = 2)
Spec == Init /\ [][Next]_x
PropTaut == ([]<><<A>>_x) \/ (<>[][~A]_x)
====
