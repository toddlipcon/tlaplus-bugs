---- MODULE ExceptOOD ----
EXTENDS Sequences, TLC
VARIABLE f, s, r
Init == f = (1 :> 10 @@ 3 :> 30) /\ s = <<10, 20>> /\ r = [a |-> 10]
Next ==
  /\ f' = [f EXCEPT ![2] = 99]
  /\ s' = [s EXCEPT ![3] = 99]
  /\ r' = [r EXCEPT !.b = 99]
Inv == f = (1 :> 10 @@ 3 :> 30) /\ s = <<10, 20>> /\ r = [a |-> 10]
====
