---- MODULE DoublePrimeMin ----
VARIABLE x
Op(a) == a'
Unch(a) == UNCHANGED a
Init == x = 0
Next == x' = 1 /\ Unch(x') /\ ((Op(x')) = 1) /\ ((x')' = 1)
Inv == x = 0
====
