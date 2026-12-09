---- MODULE ConcSub ----
VARIABLE x, y
A == INSTANCE AbsSub WITH a <- x, b <- y
Init == x = 0 /\ y = 0
Next == (x = 0 /\ x' = 0 /\ y' = 99) \/ UNCHANGED <<x, y>>
Spec == Init /\ [][Next]_<<x, y>>
RefProp == A!Init /\ [][A!Next]_x
====
