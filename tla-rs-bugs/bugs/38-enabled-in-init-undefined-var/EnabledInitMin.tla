---- MODULE EnabledInitMin ----
EXTENDS Integers
VARIABLE x
Act == x' \in {1, 2} /\ x' > 10
Init == x = IF ENABLED Act THEN 1 ELSE 0
Next == UNCHANGED x
Inv == x = 0
====
