---- MODULE WFQualMin ----
EXTENDS Integers
VARIABLE x
I == INSTANCE SubOpMin WITH v <- x
Init == x = 0
Act == x = 0 /\ x' = 1
Next == Act \/ UNCHANGED x
Spec == Init /\ [][Next]_I!w /\ WF_I!w(Act)
Prop == <>(x = 1)
====
