---- MODULE AssumeTemp ----
VARIABLE x
  ---- MODULE M ----
  CONSTANT C
  ASSUME C
  ====
I == INSTANCE M WITH C <- [](x = 0)
Init == x = 0
Next == UNCHANGED x
====
