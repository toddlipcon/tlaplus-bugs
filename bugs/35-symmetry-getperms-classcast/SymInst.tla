---- MODULE SymInst ----
CONSTANT Nodes
VARIABLE x
INSTANCE SymMod
Init == x \in Nodes
Next == UNCHANGED x
====
