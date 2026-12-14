---- MODULE SymCanonical3Min ----
EXTENDS Naturals, TLC
CONSTANT M
Sym == Permutations(M)
VARIABLE x
Init == x = [u \in M, v \in M |-> FALSE]
Next == \E u \in M, v \in M : x' = [x EXCEPT ![u, v] = TRUE]
Inv == TRUE
====
