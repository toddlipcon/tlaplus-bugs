---- MODULE BagsSqSub ----
EXTENDS Bags, Integers
VARIABLE x
Init == x = 0
Next == UNCHANGED x
InvZero == ~([z \in {1} |-> 0] \sqsubseteq EmptyBag)
InvOverflow == ~([z \in {1} |-> 2147483647] \sqsubseteq [z \in {1} |-> -1])
InvBagIn == BagIn(1, [z \in {1} |-> 0]) <=> (1 \in BagToSet([z \in {1} |-> 0]))
====
