---- MODULE LiveRecover ----
EXTENDS Naturals
VARIABLE x
Init == x = 0
Slow(v) == ~(\E a \in 1..2700 : \E b \in 1..2700 : a + b + v < 0)
Next ==
    \/ (x = 0 /\ x' \in {1, 2})
    \/ (x = 1 /\ Slow(x) /\ x' = 99)
    \/ (x = 2 /\ x' = 2)
    \/ (x = 99 /\ x' = 99)
Spec == Init /\ [][Next]_x /\ WF_x(Next)
Prop == (x = 2) ~> (x = 99)
====
