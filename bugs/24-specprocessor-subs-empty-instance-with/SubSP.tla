---- MODULE SubSP ----
EXTENDS Integers
CONSTANT C
VARIABLE v
MyWF(A) == WF_v(A)
NextAct == v < C + 2 /\ v' = v + 1
SpecWrapWF == (v = C) /\ [][NextAct]_v /\ MyWF(NextAct)
SpecDirectWF == (v = C) /\ [][NextAct]_v /\ WF_v(NextAct)

S(k) == (v = C) /\ [][v < C + 2 /\ v' = v + k]_v
SWrap == S(1)

PAct(k) == [][v' < k]_v
PActWrap == PAct(C + 2)
====
