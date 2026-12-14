---- MODULE SymSetIf ----
EXTENDS Sequences, Naturals
VARIABLE x
Init == x = 0
Next == (<<1>> \in (IF x = 0 THEN Seq({1, 2}) ELSE {<<1>>})) /\ x' = 1
Inv == x \in {0, 1}
====
