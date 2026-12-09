---- MODULE SweepBugMin ----
EXTENDS Naturals
CONSTANT N
VARIABLE x
Init == x = 0
Next == x < N /\ x' = x + 1
Inv == x < 2
====
