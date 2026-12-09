---- MODULE NamedInstSpecMin ----
EXTENDS Naturals
VARIABLE x
M == INSTANCE SubSpecMin WITH v <- x
Spec == M!SpecDirect
Prop == <>(x = 1)
====
