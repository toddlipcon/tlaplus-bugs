---- MODULE PrimeLetRecMin ----
EXTENDS Naturals
VARIABLE x
Init == x = 0
Next == x' = 1 /\ (LET F[i \in 0..1] == IF i = 0 THEN x ELSE F[0] IN F[1])' = 1
Inv == x = 0
====
