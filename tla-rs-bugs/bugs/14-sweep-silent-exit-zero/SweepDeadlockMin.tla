---- MODULE SweepDeadlockMin ----
EXTENDS Naturals
CONSTANT N
VARIABLE x
Init == x = 0
Next == x < N /\ x' = x + 1
Spec == Init /\ [][Next]_x
Prop == <>(x = N + 1)
====
