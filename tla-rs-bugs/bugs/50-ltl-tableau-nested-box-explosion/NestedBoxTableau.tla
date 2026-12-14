---- MODULE NestedBoxTableau ----
EXTENDS Integers
VARIABLE step
Init == step = 0
Next == (step < 1 /\ step' = step + 1) \/ UNCHANGED step
Spec == Init /\ [][Next]_step
Prop ==
  ([][](step >= 1) \/ [][](step >= 2) \/ [][](step >= 3) \/ [][](step >= 4) \/ [][](step >= 5))
  /\ <>([][](step >= 6) \/ [][](step >= 7))
====
