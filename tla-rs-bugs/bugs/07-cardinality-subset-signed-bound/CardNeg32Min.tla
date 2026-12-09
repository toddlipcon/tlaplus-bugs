---- MODULE CardNeg32Min ----
EXTENDS FiniteSets, Integers
VARIABLE x
Init == x = 0
Next == UNCHANGED x
InvGe == {S \in SUBSET {1, 2} : Cardinality(S) >= -1} = SUBSET {1, 2}
InvLe == {S \in SUBSET {1, 2} : Cardinality(S) <= -1} = {}
InvLt == {S \in SUBSET {1, 2} : Cardinality(S) < -1} = {}
InvMul == {S \in SUBSET {1, 2} : Cardinality(S) * 2 > -1} = SUBSET {1, 2}
====
