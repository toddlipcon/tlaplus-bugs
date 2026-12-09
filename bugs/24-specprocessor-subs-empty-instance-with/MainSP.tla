---- MODULE MainSP ----
EXTENDS Integers
VARIABLE x
M == INSTANCE SubSP WITH C <- 0, v <- x
SpecWrapWF == M!SpecWrapWF
SpecDirectWF == M!SpecDirectWF
SpecDirectS == M!S(1)
SpecWrapS == M!SWrap
ActDirect == M!PAct(2)
ActWrap == M!PActWrap
PropLive == <>(x = 2)
====
