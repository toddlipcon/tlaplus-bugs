---- MODULE LiveBfsTidx ----
VARIABLE x
Init == x = 0
Next ==
    \/ (x = 0 /\ x' = 1)
    \/ (x = 1 /\ x' = 2)
    \/ (x = 2 /\ x' = 0)
    \/ (x = 1 /\ x' = 0)
Spec == Init /\ [][Next]_x
Prop == ~([]<>( (x = 1) /\ <>(x = 2) ))
====
