---- MODULE SanyTemp ----
VARIABLE x
Op(A) == []A
Spec == (x = 0) /\ [][x' = x]_x
P1 == [](LET y == 1 IN x' = y)
P2 == <>(LET y == 1 IN x' = y)
P3 == [](L :: (x' = 1))
P4 == Op(x' = 1)
P5 == []<>(LET y == 0 IN x' = x)
====
