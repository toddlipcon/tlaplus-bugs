---- MODULE ModTick ----
EXTENDS Naturals, TLC
Tick == IF TLCSet(1, TLCGet(1) + 1) THEN TLCGet(1) ELSE 0
====
