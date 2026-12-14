---- MODULE BisimViewLiveness ----
EXTENDS Naturals
VARIABLES x, y
vars == <<x, y>>
Go1 == x = 0 /\ x' = 1 /\ y' = y
Back0 == x = 1 /\ x' = 0 /\ y' = 1 - y
Flip == x = 0 /\ x' = 0 /\ y' = 1 - y
Init == x = 0 /\ y = 0
Next == Go1 \/ Back0 \/ Flip
Spec == Init /\ [][Next]_vars /\ WF_vars(Flip)
Prop == (<>(x = 1)) => []<>(x = 1)
V == x
====
