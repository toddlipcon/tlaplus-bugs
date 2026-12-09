---- MODULE SubscriptQualMin ----
EXTENDS Integers
VARIABLE x
I == INSTANCE SubOpMin WITH v <- x
Init == x = 0
Act == x' = 1
Spec == Init /\ [][Act]_I!w
Prop == <>(x = 1)
====
