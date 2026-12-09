---- MODULE SinglePrimeLamFN ----
EXTENDS Naturals
VARIABLE v, y
  ---- MODULE Sub ----
  EXTENDS Sequences
  VARIABLE v2
  Op == ENABLED (v2' = 1 /\ (SelectSeq(<<1, 2>>, LAMBDA a : a = v2))' = <<1>>)
  ====
I == INSTANCE Sub WITH v2 <- v + 10
Init == v = 0 /\ y = 0
Next == (I!Op /\ y' = 1 /\ UNCHANGED v) \/ UNCHANGED <<v, y>>
Inv == y = 0
====
