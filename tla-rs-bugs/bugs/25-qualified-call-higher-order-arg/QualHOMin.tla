---- MODULE QualHOMin ----
EXTENDS Naturals
VARIABLE x
M == INSTANCE ModHO
Inc(z) == z + 1
Init == x = M!Apply(Inc, 5)
Next == UNCHANGED x
Inv == x = 6
====
