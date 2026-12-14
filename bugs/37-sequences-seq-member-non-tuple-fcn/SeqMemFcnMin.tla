---- MODULE SeqMemFcnMin ----
EXTENDS Sequences, Integers
VARIABLE x
Init == x = 0
Next == UNCHANGED x
Inv == [i \in 0..1 |-> 1] \notin Seq({1}) /\ [i \in {1, 3} |-> 1] \notin Seq({1})
====
