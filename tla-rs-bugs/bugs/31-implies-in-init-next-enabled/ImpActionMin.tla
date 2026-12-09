---- MODULE ImpActionMin ----
EXTENDS Integers
VARIABLES x, y
Init == x = 0 /\ y = 0
Next == (x = 0 => UNCHANGED x) /\ y' = 1
Inv == x = 0
====
