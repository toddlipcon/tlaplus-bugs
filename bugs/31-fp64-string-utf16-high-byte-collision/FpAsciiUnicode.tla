---- MODULE FpAsciiUnicode ----
VARIABLE x
Init == x = "A"
Next == (x = "A" /\ x' = "Ł") \/ (x = "Ł" /\ x' = "boom")
Inv == x /= "boom"
====
