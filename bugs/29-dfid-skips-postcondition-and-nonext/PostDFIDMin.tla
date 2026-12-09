---- MODULE PostDFIDMin ----
EXTENDS TLC
VARIABLE x
Init == x = 0
Next == (x = 0 /\ x' = 1) \/ (x = 1 /\ UNCHANGED x)
Spec == Init /\ [][Next]_x
PostFalse == TLCGet("diameter") = 99
====
