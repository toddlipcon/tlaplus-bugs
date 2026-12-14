---- MODULE SymLabel ----
EXTENDS TLC
CONSTANT Nodes
VARIABLE x
Sym == L1 :: Permutations(Nodes)
Init == x \in Nodes
Next == UNCHANGED x
====
