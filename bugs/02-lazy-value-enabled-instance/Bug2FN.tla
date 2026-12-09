---- MODULE Bug2FN ----
VARIABLE x
  ---- MODULE M ----
  VARIABLE v
  Op == ENABLED (LET z == v' = 1 IN (v' = 1 /\ ~z) \/ (v' = 2 /\ ~z))
  ====
I == INSTANCE M WITH v <- x
Init == x = 0
Next == UNCHANGED x
Inv == ~I!Op
====
