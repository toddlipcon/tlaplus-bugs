---- MODULE UnnamedInstCapture ----
VARIABLE y, z
INSTANCE ModCap WITH c <- y
Init == y = 1 /\ z = 0
Next == (y' = 1 /\ Op(2) /\ z' = 1) \/ UNCHANGED <<y, z>>
Inv == z = 0
====
