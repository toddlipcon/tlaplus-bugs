---- MODULE SymTraceMin ----
EXTENDS Naturals, TLC
CONSTANT M
VARIABLES x, y, pc
Sym == Permutations(M)
Init == \E a, b \in M : a # b /\ x = a /\ y = b /\ pc = 0
Next == (pc = 0 /\ pc' = 1 /\ x' = y /\ y' = x) \/ (pc = 1 /\ pc' = 2 /\ UNCHANGED <<x, y>>)
Inv == pc < 2
====
