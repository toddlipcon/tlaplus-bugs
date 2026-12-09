---- MODULE PartialPrimeMin ----
VARIABLE f
Init == f = <<10, 20>>
Next == f'[1] = 99
Inv == f[2] = 20
====
