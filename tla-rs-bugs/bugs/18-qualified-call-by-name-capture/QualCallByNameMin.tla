---- MODULE QualCallByNameMin ----
EXTENDS Naturals, TLC
VARIABLE x
M == INSTANCE ModTick
Double(v) == v + v
Init == TLCSet(1, 0) /\ x = Double(M!Tick)
Next == UNCHANGED x
Inv == x = 2
====
