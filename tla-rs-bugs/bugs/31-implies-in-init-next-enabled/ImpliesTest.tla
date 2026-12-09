---- MODULE ImpliesTest ----
EXTENDS Integers
VARIABLES x, y
Init_Imp == y = 0 /\ (y = 0 => x = 1)
Init_Ok == x = 0 /\ y = 0
N_Imp == (x = 0 => x' = 1) /\ y' = 0
N_ImpEnabled == ENABLED ((x = 0 => x' = 1) /\ y' = 0) /\ x' = 1 /\ y' = 0
N_IfPrimed == x' \in {1, 2} /\ (IF x' = 1 THEN y' = 10 ELSE y' = 20)
Inv_Not1 == x # 1
Inv_NotTen == y # 10
====
