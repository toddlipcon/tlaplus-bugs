---- MODULE TestPcalTailCallFN ----
EXTENDS Sequences, TLC
(* --algorithm TailCallFN
variables bad = FALSE;

procedure Q()
begin
  Q1: skip;
  Q2: return;
end procedure;

procedure P(a)
begin
  P1: if a = 1 then
        call P(2);
  P2:   if a = 1 then
          bad := TRUE;
        end if;
        return;
      else
        call Q();
        return;
      end if;
end procedure;

begin
  Main: call P(1);
end algorithm; *)
\* BEGIN TRANSLATION (chksum(pcal) = "1b47751e" /\ chksum(tla) = "bfed08e9")
CONSTANT defaultInitValue
VARIABLES pc, bad, stack, a

vars == << pc, bad, stack, a >>

Init == (* Global variables *)
        /\ bad = FALSE
        (* Procedure P *)
        /\ a = defaultInitValue
        /\ stack = << >>
        /\ pc = "Main"

Q1 == /\ pc = "Q1"
      /\ TRUE
      /\ pc' = "Q2"
      /\ UNCHANGED << bad, stack, a >>

Q2 == /\ pc = "Q2"
      /\ pc' = Head(stack).pc
      /\ stack' = Tail(stack)
      /\ UNCHANGED << bad, a >>

Q == Q1 \/ Q2

P1 == /\ pc = "P1"
      /\ IF a = 1
            THEN /\ /\ a' = 2
                    /\ stack' = << [ procedure |->  "P",
                                     pc        |->  "P2",
                                     a         |->  a ] >>
                                 \o stack
                 /\ pc' = "P1"
            ELSE /\ stack' = << [ procedure |->  "Q",
                                  pc        |->  Head(stack).pc ] >>
                              \o Tail(stack)
                 /\ pc' = "Q1"
                 /\ a' = a
      /\ bad' = bad

P2 == /\ pc = "P2"
      /\ IF a = 1
            THEN /\ bad' = TRUE
            ELSE /\ TRUE
                 /\ bad' = bad
      /\ pc' = Head(stack).pc
      /\ a' = Head(stack).a
      /\ stack' = Tail(stack)

P == P1 \/ P2

Main == /\ pc = "Main"
        /\ /\ a' = 1
           /\ stack' = << [ procedure |->  "P",
                            pc        |->  "Done",
                            a         |->  a ] >>
                        \o stack
        /\ pc' = "P1"
        /\ bad' = bad

(* Allow infinite stuttering to prevent deadlock on termination. *)
Terminating == pc = "Done" /\ UNCHANGED vars

Next == Q \/ P \/ Main
           \/ Terminating

Spec == Init /\ [][Next]_vars

Termination == <>(pc = "Done")

\* END TRANSLATION 
NoBad == ~bad
====
