---- MODULE TupleBug ----
EXTENDS Integers
VARIABLE x
Init == x = 0
Next == UNCHANGED x

S1 == {<<1, 2, 3>>}
S2 == S1 \cup {t \in (1..2) \X (1..2) : FALSE}

InvArity == {<<a, b>> \in S1 : a + b = 3} = {<<1, 2, 3>>}
InvMismatch == {<<a, b>> \in S1 : a + b = 3} = {<<a, b>> \in S2 : a + b = 3}
InvFcnCast == {<<a, b>> \in {[i \in 1..2 |-> i * 10]} : a + b = 30} = {<<10, 20>>}
InvShort == {<<a, b>> \in {<<1>>} : TRUE} = {}
InvForallFcn == \A <<a, b>> \in {[i \in 1..2 |-> i * 10]} : a + b = 30
====
