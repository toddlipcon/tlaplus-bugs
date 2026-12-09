---- MODULE BagsAddOverflow ----
EXTENDS Integers, Bags
VARIABLE x
Big == 9223372036854775807
Init == x = ([e \in {"a"} |-> Big] \oplus [e \in {"a"} |-> 1])["a"]
Next == UNCHANGED x
Inv == x > 0
====
