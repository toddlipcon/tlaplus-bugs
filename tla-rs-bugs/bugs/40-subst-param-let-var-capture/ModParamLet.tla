---- MODULE ModParamLet ----
EXTENDS Naturals
CONSTANT c
Val == LET G(a) == c + a IN G(10)
====
