---- MODULE SFAngleMin ----
EXTENDS Naturals
VARIABLE x
Init == x = 0
A == x = 0 /\ x' = 1
Next == A \/ UNCHANGED x
Spec == Init /\ [][Next]_x /\ SF_x(<<A>>_x)
Prop == <>(x = 1)
====
