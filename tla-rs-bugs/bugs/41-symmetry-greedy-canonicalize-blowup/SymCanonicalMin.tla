---- MODULE SymCanonicalMin ----
EXTENDS Naturals, TLC
CONSTANT M
Sym == Permutations(M)
VARIABLE x
Init == x = [u \in M, v \in M |-> u = v]
Next == \E u \in M, v \in M : x' = [x EXCEPT ![u, v] = TRUE]
Inv == TRUE
====
