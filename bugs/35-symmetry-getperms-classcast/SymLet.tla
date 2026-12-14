---- MODULE SymLet ----
EXTENDS TLC
CONSTANT Nodes
VARIABLE x
Sym == LET S == Nodes IN Permutations(S)
Init == x \in Nodes
Next == UNCHANGED x
====
