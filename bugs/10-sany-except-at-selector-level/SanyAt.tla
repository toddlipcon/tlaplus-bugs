---- MODULE SanyAt ----
VARIABLE x
Op(C) == [[i \in {1, 2} |-> i] EXCEPT ![C] = @']
A == Op(x')
B == [[i \in {1, 2} |-> i] EXCEPT ![x'] = UNCHANGED @]
Init == x = 1
Next == x' = 2 /\ Op(x')[1] = 1 /\ B[1] = 1
====
