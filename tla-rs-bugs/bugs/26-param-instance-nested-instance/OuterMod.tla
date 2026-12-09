---- MODULE OuterMod ----
CONSTANT K
J == INSTANCE InnerMod WITH A <- K
Val == J!Res
====
