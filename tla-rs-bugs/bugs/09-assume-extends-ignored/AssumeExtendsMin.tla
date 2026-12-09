---- MODULE AssumeExtendsMin ----
EXTENDS ExtBad
VARIABLE x
Init == x = V
Next == UNCHANGED x
Inv == x = 1
====
