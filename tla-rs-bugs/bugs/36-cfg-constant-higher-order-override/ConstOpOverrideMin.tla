---- MODULE ConstOpOverrideMin ----
EXTENDS Naturals
CONSTANT Combine(_, _)
MyComb(a, b) == a + b
VARIABLE x
Init == x = Combine(2, 3)
Next == UNCHANGED x
Inv == x = 5
====
