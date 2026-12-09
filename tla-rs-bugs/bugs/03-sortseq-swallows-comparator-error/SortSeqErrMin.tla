---- MODULE SortSeqErrMin ----
EXTENDS Integers, Sequences, TLC
VARIABLE x
Init == x = SortSeq(<<2, 1>>, LAMBDA a, b : (a \div 0) < b)
Next == UNCHANGED x
Inv == x = <<2, 1>>
====
