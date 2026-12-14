---- MODULE LiveStutterTrace ----
EXTENDS Integers
VARIABLE x, y
vars == <<x, y>>
Init == (x = 2 /\ y = 0)
A0 == (x = 0 /\ y = 1 /\ x' = 2 /\ y' = 1) \/ (x = 2 /\ y = 1 /\ x' = 0 /\ y' = 1)
A1 == (x = 2 /\ y = 0 /\ x' = 0 /\ y' = 1)
Next == A0 \/ A1
Spec == Init /\ [][Next]_vars /\ WF_<<x, y>>(A0) /\ ((x = y) ~> (x = 0))
Prop == <>(\A k \in {0, 1} : [](x = k => <> (y = k)))
====
