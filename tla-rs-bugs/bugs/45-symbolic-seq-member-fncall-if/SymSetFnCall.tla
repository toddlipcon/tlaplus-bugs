---- MODULE SymSetFnCall ----
EXTENDS Sequences, Naturals
VARIABLE x
SeqOf(S) == Seq(S)
Init == x = 0
Next == (<<1>> \in SeqOf({1, 2})) /\ x' = 1
Inv == x \in {0, 1}
====
