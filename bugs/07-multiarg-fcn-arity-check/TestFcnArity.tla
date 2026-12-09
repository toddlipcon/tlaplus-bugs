---- MODULE TestFcnArity ----
VARIABLE x
F == [a \in {1}, b \in {2} |-> x' = a]
Init == x = 0
Next == F[<<1, 2, 3>>]
Inv == x = 0
====
