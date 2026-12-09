---- MODULE TestSanyHO ----
VARIABLE x
K1(G(_)) == G(x')
K2(G(_), z) == G(z)
L1(F(_)) == K1(LAMBDA a : F(a))
L2(F(_)) == LET G(a) == F(a) IN K1(G)
L3(F(_), y) == K2(LAMBDA a : F(a), y)
L4(F(_), y) == LET G(a) == F(a) IN K2(G, y)
PrimeIt(b) == b' = b
Unch(b) == UNCHANGED b
BoxAct(b) == [b]_x
P1 == L1(PrimeIt)
P2 == L2(PrimeIt)
P3 == L1(Unch)
P4 == L2(Unch)
P5 == L3(PrimeIt, x')
P6 == L4(PrimeIt, x')
P7 == L3(Unch, x')
P8 == L4(Unch, x')
P9 == []<>L3(BoxAct, [](x = 0))

Init == x = 0
Next == x' = 1 /\ P3
Next_ok == x' = x
====
