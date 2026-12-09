---- MODULE UnchExprMin ----
EXTENDS Integers
VARIABLES x, y
Init == x = 0 /\ y = 0
Next == UNCHANGED << <<x>>, y >>
====
