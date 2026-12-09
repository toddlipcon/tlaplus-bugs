---- MODULE StateTraceMisattr ----
VARIABLE x
Init == x = 0
Next ==
  \/ (x = 0 /\ x' = 1)
  \/ (x = 1 /\ x' = 2)
  \/ (x = 2 /\ x' = 3)
  \/ (x = 3 /\ x' = 0)
  \/ (x = 0 /\ x' = 3)
  \/ (x = 3 /\ x' = 4)
  \/ (x = 4 /\ x' = 3)
Spec == Init /\ [][Next]_x /\ WF_x(Next)
PropViolated == <>[](x # 4)
PropActuallyHolds == []((x = 1) => <>(x = 2))
====
