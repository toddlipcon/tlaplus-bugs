---- MODULE PostDFIDInitOnly ----
EXTENDS TLC
VARIABLE x
Init == x = 0
Post == TLCSet(1, 0) /\ Assert(FALSE, "PostViolated")
====
