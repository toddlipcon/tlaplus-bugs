---- MODULE ProperSubsetMin ----
EXTENDS Naturals
VARIABLE x
Init == x = 0
Next == UNCHANGED x
InvPow == ~(SUBSET {1} \subset SUBSET {1})
InvRec == ~({[a |-> 1]} \subset [a : {1}])
InvFn == ~({[k \in {1} |-> 1]} \subset [{1} -> {1}])
InvCart == ~({<<1, 2>>} \subset ({1} \X {2}))
====
