---- MODULE NamedOpStdlibMin ----
EXTENDS Integers, Sequences, Bags, TLC
VARIABLE x
IsPos(z) == z > 0
Inc(z) == z + 1
Init == x = <<SelectSeq(<<-1, 2>>, IsPos), BagOfAll(Inc, SetToBag({1}))>>
Next == UNCHANGED x
Inv == x = << <<2>>, (2 :> 1) >>
====
