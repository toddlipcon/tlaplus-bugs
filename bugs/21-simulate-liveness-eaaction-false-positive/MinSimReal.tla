---- MODULE MinSimReal ----
VARIABLE x
Init == x = 0
Next ==
  \/ (x = 0 /\ x' = 1)
  \/ (x = 1 /\ x' = 2)
  \/ (x = 2 /\ x' = 0)
  \/ (x = 0 /\ x' = 2)
  \/ (x = 2 /\ x' = 1)
Spec == Init /\ [][Next]_x /\ WF_x(Next)
PropValid == (<>[][~(x = 0 /\ x' = 2) /\ ~(x = 2 /\ x' = 1)]_x) => (<>[][~(x = 0 /\ x' = 2)]_x)
====
