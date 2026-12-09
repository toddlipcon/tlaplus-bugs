---- MODULE PrecEvalMin ----
EXTENDS Integers
VARIABLE x
Init == x = 0
Next == UNCHANGED x
InvNegPow == (-2 ^ 2) = -4
InvTimesCup == ({<<1, 1>>} \cup {2} \X {3}) = {<<1, 1>>, <<2, 3>>}
====
