---- MODULE TestFcnArityAll ----
EXTENDS Naturals
VARIABLE x
F == [a \in Nat, b \in Nat |-> a = 1]
G == [a \in {1}, b \in {2} |-> a = 1]
H == [a \in Nat, b \in Nat |-> a]
H_ex == [H EXCEPT ![<<1, 2, 3>>] = 99]
Init == x = 0
Next == UNCHANGED x
InvNat == <<1, 2, 3>> \notin DOMAIN F /\ F[<<1, 2, 3>>] = TRUE
InvLazy == [a \in {1}, b \in {2} |-> a = 1][<<1, 2, 3>>] = TRUE
InvExcept == H_ex[<<1, 2, 3>>] = 99
InvRcd == G[<<1, 2, 3>>] = TRUE
InvShort == [a \in {1}, b \in {2} |-> a = 1][<<1>>] = TRUE
InvEnabled == ~ENABLED ([a \in {1}, b \in {2} |-> x' = a][<<1, 2, 3>>])
====
