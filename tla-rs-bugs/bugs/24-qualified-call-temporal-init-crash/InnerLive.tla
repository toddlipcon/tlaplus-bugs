---- MODULE InnerLive ----
VARIABLE v
Live == <>(v = 1)
Fair == WF_v(v = 0 /\ v' = 1)
====
