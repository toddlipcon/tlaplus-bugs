---- MODULE BagsSqSubMin ----
EXTENDS Bags, Integers
VARIABLE x
Init == x = 0
Next == UNCHANGED x
InvZero == ~([z \in {1} |-> 0] \sqsubseteq EmptyBag)
InvBagIn == BagIn(1, [z \in {1} |-> 0]) <=> (1 \in BagToSet([z \in {1} |-> 0]))
====
