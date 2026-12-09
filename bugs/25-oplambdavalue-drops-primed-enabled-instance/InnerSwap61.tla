---- MODULE InnerSwap61 ----
EXTENDS Naturals, Sequences
VARIABLE x, y
Op == ENABLED (x' = 1 /\ y' = 2 /\ (SelectSeq(<<1, 2>>, LAMBDA a : a = x))' = <<1>>)
OpPure == ENABLED (x' = 1 /\ y' = 2 /\
  (LET F[i \in 0..2] == IF i = 0 THEN <<>> ELSE IF <<1, 2>>[i] = x THEN Append(F[i - 1], <<1, 2>>[i]) ELSE F[i - 1] IN F[2])' = <<1>>)
====
