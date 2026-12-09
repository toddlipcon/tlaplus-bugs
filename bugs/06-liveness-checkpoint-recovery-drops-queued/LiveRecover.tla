---- MODULE LiveRecover ----
EXTENDS Naturals
VARIABLE x
Init == x = 0
Slow1(v) == ~(\E a \in 1..2500 : \E b \in 1..2500 : a + b + v < 0)
Slow2(v) == ~(\E a \in 1..1500 : \E b \in 1..1500 : a + b + v < 0)
Next ==
    \/ (x = 0 /\ x' \in {1, 2})
    \/ (x = 1 /\ Slow1(x) /\ x' = 99)
    \/ (x = 2 /\ Slow2(x) /\ x' = 2)
    \/ (x = 99 /\ x' = 99)
Spec == Init /\ [][Next]_x /\ WF_x(Next)
Prop == (x = 2) ~> (x = 99)
====
