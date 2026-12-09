---- MODULE SimTabWF ----
VARIABLE x
Init == x = 0
Next == x' = x
Spec == Init /\ [][Next]_x /\ WF_x(Next)
Prop == [](x = 0 => <>[](x = 1))
====
