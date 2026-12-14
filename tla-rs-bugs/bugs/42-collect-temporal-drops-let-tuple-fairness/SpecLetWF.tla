---- MODULE SpecLetWF ----
EXTENDS Integers
VARIABLE x
Init == x = 0
Step(a) == x = 0 /\ x' = a
Next == Step(1) \/ (x = 1 /\ UNCHANGED x)
Spec == Init /\ [][Next]_x /\ (LET k == 1 IN WF_x(Step(k)))
Prop == <>(x = 1)
====
