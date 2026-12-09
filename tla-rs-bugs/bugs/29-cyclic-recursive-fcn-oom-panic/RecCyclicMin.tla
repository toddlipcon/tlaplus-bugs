---- MODULE RecCyclicMin ----
EXTENDS Integers
VARIABLE x
f[n \in 0..1] == f[1 - n]
Init == x = f[0]
Next == UNCHANGED x
Inv == TRUE
====
