---- MODULE SetMapInMin ----
EXTENDS Naturals
VARIABLE x
Init == x = 0
Next == UNCHANGED x
Inv_Ok == {(k \in {1, 2}) : k \in {1, 3}} = {TRUE, FALSE}
Inv_FN == {(k \in {1, 2}) : k \in {1, 3}} = {1}
====
