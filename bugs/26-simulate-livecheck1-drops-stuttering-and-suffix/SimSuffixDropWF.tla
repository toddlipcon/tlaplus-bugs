---- MODULE SimSuffixDropWF ----
EXTENDS Integers
VARIABLE x
Init == x = 0
Next == \/ (x = 0 /\ x' \in 1..50)
        \/ (x \in 1..49 /\ x' = 0)
        \/ (x = 50 /\ x' = 50)
Spec == Init /\ [][Next]_x /\ WF_x(Next)
Prop == [](x = 50 => <>[](x = 51))
====
