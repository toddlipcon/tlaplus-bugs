---- MODULE SymEmpty ----
CONSTANT Nodes
VARIABLE x
Sym == {}
Init == x \in Nodes
Next == UNCHANGED x
====
