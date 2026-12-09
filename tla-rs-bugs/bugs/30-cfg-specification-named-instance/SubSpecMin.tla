---- MODULE SubSpecMin ----
EXTENDS Naturals
VARIABLE v
SpecDirect == (v = 0) /\ [][v = 0 /\ v' = 1]_v /\ WF_v(v = 0 /\ v' = 1)
====
