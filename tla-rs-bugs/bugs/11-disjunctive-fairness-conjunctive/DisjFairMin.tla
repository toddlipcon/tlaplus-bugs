---- MODULE DisjFairMin ----
EXTENDS Naturals
VARIABLE x
Init == x = 0
A == x = 0 /\ x' = 1
B == x = 1 /\ x' = 2
Next == A \/ B \/ UNCHANGED x
Spec == Init /\ [][Next]_x /\ (WF_x(B) \/ WF_x(A))
Prop == <>(x = 1)
====
