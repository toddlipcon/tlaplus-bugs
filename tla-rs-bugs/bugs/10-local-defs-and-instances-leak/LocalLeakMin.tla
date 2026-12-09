---- MODULE LocalLeakMin ----
EXTENDS ExtLoc
VARIABLE x
Init == x = Secret
Next == UNCHANGED x
Inv == x = 40
====
