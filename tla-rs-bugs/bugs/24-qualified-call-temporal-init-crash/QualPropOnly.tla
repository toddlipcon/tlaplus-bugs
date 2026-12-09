---- MODULE QualPropOnly ----
VARIABLE v
I == INSTANCE InnerLive WITH v <- v
Init == v = 0
Next == (v = 0 /\ v' = 1) \/ UNCHANGED v
Spec == Init /\ [][Next]_v /\ WF_v(Next)
Prop == I!Live
====
