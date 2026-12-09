---- MODULE QualCaptureTest ----
EXTENDS Naturals
VARIABLE x
P(y) == INSTANCE ModPure WITH K <- y
Foo(v) == LET y == 99 IN v
Init == \E y \in {1} : x = Foo(P(y)!Val)
Next == UNCHANGED x
Inv == x = 1
====
