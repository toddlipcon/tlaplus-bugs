---- MODULE OverrideBuiltinMin ----
EXTENDS Naturals, Sequences
VARIABLE x
MyLen(s) == 99
Init == x = MyLen(<<1, 2>>)
Next == UNCHANGED x
Inv == x = 2
====
