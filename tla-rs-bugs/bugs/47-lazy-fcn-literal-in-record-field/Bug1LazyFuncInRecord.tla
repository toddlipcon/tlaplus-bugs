---- MODULE Bug1LazyFuncInRecord ----
EXTENDS Integers
VARIABLE x
Init == x = 0
Next == x' = x
Inv == [a |-> [k \in {1} |-> [m \in {1} |-> m][2]], b |-> FALSE]["b"] => FALSE
====
