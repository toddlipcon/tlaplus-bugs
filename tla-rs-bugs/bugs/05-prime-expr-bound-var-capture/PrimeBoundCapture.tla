---- MODULE PrimeBoundCapture ----
VARIABLE x, y
I == INSTANCE InnerPrimeCap WITH y <- y
Init == x = 0 /\ y = 0
Next == (x' = 0 /\ I!Check) \/ UNCHANGED <<x, y>>
Inv == y = 0
====
