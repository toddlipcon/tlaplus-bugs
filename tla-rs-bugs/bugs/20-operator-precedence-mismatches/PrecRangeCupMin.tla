---- MODULE PrecRangeCupMin ----
EXTENDS Naturals
VARIABLE x
Init == x = 0
Next == UNCHANGED x
Inv == (1..2 \cup 3..4) = {1, 2, 3, 4} /\ (1..3 \ {2}) = {1, 3}
====
