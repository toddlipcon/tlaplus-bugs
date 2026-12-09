---- MODULE MixedTemporalDisj ----
VARIABLE x
Init == x = 0
Next == UNCHANGED x
Prop1 == <>[][Next]_x
Prop2 == <>[]<>(x = 0)
====
