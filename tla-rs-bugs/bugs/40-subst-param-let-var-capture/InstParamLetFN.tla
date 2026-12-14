---- MODULE InstParamLetFN ----
EXTENDS Naturals
VARIABLE a
I == INSTANCE ModParamLet WITH c <- a
Init == a = 1
Next == UNCHANGED a
Inv == I!Val # 11
====
