---- MODULE FairParamDropMin ----
EXTENDS Naturals
VARIABLE x
Init == x = 0
Step == x = 0 /\ x' = 1
Next == Step \/ UNCHANGED x
MyWF(A) == WF_x(A)
Spec == Init /\ [][Next]_x /\ MyWF(Step)
Prop == <>(x = 1)
====
