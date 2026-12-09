---- MODULE Mod_LocalInstLeak ----
EXTENDS ModLocInst
VARIABLE x
Init == x = M!Val
Next == UNCHANGED x
Inv == x = 7
====
