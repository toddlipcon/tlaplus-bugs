---- MODULE Bug6InitInvBeforeNext ----
EXTENDS Integers
VARIABLE x
Init == x \in {TRUE, FALSE}
Next == (\E a \in CASE x -> {1} : x' = FALSE) \/ x' = x
Inv == ~x
Spec == Init /\ [][Next]_x
====
