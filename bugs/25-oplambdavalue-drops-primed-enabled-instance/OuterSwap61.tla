---- MODULE OuterSwap61 ----
VARIABLE x, y, z
I == INSTANCE InnerSwap61 WITH x <- y, y <- x
Init == x = 0 /\ y = 0 /\ z = 0
Next == (I!Op /\ z' = 1 /\ UNCHANGED <<x, y>>) \/ UNCHANGED <<x, y, z>>
NextPure == (I!OpPure /\ z' = 1 /\ UNCHANGED <<x, y>>) \/ UNCHANGED <<x, y, z>>
Inv == z = 0
====
