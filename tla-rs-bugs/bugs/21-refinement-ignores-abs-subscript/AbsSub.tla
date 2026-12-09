---- MODULE AbsSub ----
VARIABLE a, b
Init == a = 0 /\ b = 0
Next == a' = 1 /\ b' = 1
Spec == Init /\ [][Next]_a
====
