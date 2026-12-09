---- MODULE TupleArityMin ----
EXTENDS Integers, TLC
VARIABLE x
S == {<<1, 2, 3>>}
F == (1 :> 10) @@ (2 :> 20) @@ ("z" :> 30)
Init == x = 0
Next == UNCHANGED x
InvMap == {a + b : <<a, b>> \in S} = {3}
InvForall == \A <<a, b>> \in S : a + b = 3
InvExists == \E <<a, b>> \in S : a + b = 3
InvChoose == (CHOOSE <<a, b>> \in S : a = 1) = <<1, 2, 3>>
InvFn == [<<a, b>> \in S |-> a + b][<<1, 2, 3>>] = 3
InvNonTuple == \A <<a, b>> \in {F} : a + b = 30
====
