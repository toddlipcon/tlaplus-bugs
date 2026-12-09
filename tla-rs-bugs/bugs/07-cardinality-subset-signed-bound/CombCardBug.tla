---- MODULE CombCardBug ----
EXTENDS Integers, FiniteSets
VARIABLE x, y, z
Init ==
  /\ x = {s \in SUBSET {1} : Cardinality(s) < 0}
  /\ y = {s \in SUBSET {1} : Cardinality(s) <= -1}
  /\ z = {s \in SUBSET {1} : Cardinality(s) * 2 > -1}
Next == UNCHANGED <<x, y, z>>
Inv ==
  /\ x # {}
  /\ y = SUBSET {1}
  /\ z # SUBSET {1}
====
