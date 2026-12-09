---- MODULE LazyTemporalParam ----
VARIABLE x
Init == x = 0
Next == UNCHANGED x
Op(P) == <>P
Prop == Op(<>(x = 0))
====
