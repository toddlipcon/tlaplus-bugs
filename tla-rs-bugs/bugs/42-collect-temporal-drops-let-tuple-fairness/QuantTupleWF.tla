---- MODULE QuantTupleWF ----
EXTENDS Integers
VARIABLE x
Init == x = 0
Step(a, b) == x = a /\ x' = b
Next == Step(0, 1) \/ (x = 1 /\ UNCHANGED x)
Fair == \A <<a, b>> \in {<<0, 1>>} : WF_x(Step(a, b))
Spec == Init /\ [][Next]_x /\ Fair
Prop == <>(x = 1)
====
