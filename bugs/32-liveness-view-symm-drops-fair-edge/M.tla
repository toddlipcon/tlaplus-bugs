---- MODULE M ----
EXTENDS Naturals, TLC
CONSTANT S
Sym == Permutations(S)
VARIABLES x, y
vars == <<x, y>>
Go1 == x = 0 /\ x' = 1 /\ y' = y
Back0 == x = 1 /\ x' = 0 /\ y' = y
Flip == x = 0 /\ \E m \in S : m # y /\ x' = 0 /\ y' = m
Init == x = 0 /\ y \in S
Next == Go1 \/ Back0 \/ Flip
Spec == Init /\ [][Next]_vars /\ WF_vars(Flip)
Prop == (<>(x = 1)) => []<>(x = 1)
====
