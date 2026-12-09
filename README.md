# TLA+ / TLC / SANY / PlusCal Bug Reproductions

Self-contained minimal reproductions for **30 confirmed bugs** (correctness, soundness, liveness, SANY level checking, PlusCal compilation, and standard-module overrides) in the TLA+ tools (`tlatools/org.lamport.tlatools/src/...`).

See also [`tla-rs-bugs/`](tla-rs-bugs/) for **38 bug directories covering 39 confirmed bug reports** in `tla-rs` (`v0.24.11`).

## Quick Start

Requires `tlc` on `$PATH` (or set `TLC=/path/to/tlc`). Optional: `tla2sany` and `pcal` on `$PATH` enable additional standalone checks, though every bug below is reproducible using `tlc` alone.

```bash
# Run all 30 bug reproductions in isolated temp directories:
./repro.sh

# Run specific bugs or filter by substring:
./repro.sh 01
./repro.sh 01 25 28
./repro.sh -v simulate
```

---

## 1. TLC Soundness Bugs (False Negatives, Bogus Transitions, & False Positives)

Bugs where TLC silently misses property violations (`exit 0` / *"No error has been found"* on violated safety or liveness specs), takes impossible transitions, or reports false positives on tautologies/valid specs.

| ID | Summary | Mode | Root Cause (`tlatools/org.lamport.tlatools/src/...`) |
| --- | --- | --- | --- |
| [01](bugs/01-fcn-lambda-except-eval/) | `OPCODE_fa` ignores `FcnLambdaValue.excepts` in `Next`, `Init`, and `ENABLED` (`exit 0` on violated `Inv`!) | BFS | `tlc2/tool/impl/Tool.java`:727-738, 1263-1273, 3230-3242 |
| [02](bugs/02-lazy-value-enabled-instance/) | `LazyValue` cache ignores `TLCStateFun` bindings in `ENABLED` + `INSTANCE` (`exit 0` on violated `Inv`!) | BFS | `tlc2/value/impl/LazyValue.java`:169-170, `tlc2/tool/TLCState.java`:275-284 |
| [03](bugs/03-liveness-fcn-lambda-except/) | `Liveness` `OPCODE_fa` drops `FcnLambdaValue.excepts` and discards `getFcnContext()` (`exit 0` on violated `~>` / `<>`!) | Liveness | `tlc2/tool/liveness/Liveness.java`:396-420 |
| [04](bugs/04-pluscal-tail-call-param-clobber/) | PlusCal `ExplodeCallReturn` drops caller procedure parameters on tail call (`exit 0` on violated `INVARIANT`!) | PlusCal + TLC | `pcal/PcalTranslate.java`:1338-1418 |
| [05](bugs/05-dfid-checkpoint-recovery-drops-init/) | `DFIDModelChecker` `-recover` drops all initial states (`exit 0` on violated `Inv`!) | DFID + Recover | `tlc2/tool/DFIDModelChecker.java`:87-96, 298-303, `DFIDWorker.java`:51-188 |
| [06](bugs/06-liveness-checkpoint-recovery-drops-queued/) | `TableauDiskGraph` `-recover` drops queued `UNDONE` states (`exit 0` on violated `~>`!) | Liveness + Recover | `tlc2/tool/liveness/AbstractDiskGraph.java`:520-550, `TableauDiskGraph.java`:106-230 |
| [07](bugs/07-multiarg-fcn-arity-check/) | Multi-arg function & `EXCEPT` omit tuple arity check (bogus `Next`, false `ENABLED`, silent out-of-domain eval) | BFS | `tlc2/tool/impl/Tool.java`:4022-4064, `tlc2/value/impl/FcnLambdaValue.java`:201-363 |
| [08](bugs/08-set-comprehension-tuple-arity/) | Unchecked tuple cast & missing arity check in `{<<a, b>> \in S : P}` and `ContextEnumerator` | BFS | `tlc2/tool/impl/Tool.java`:2480-2496, `tlc2/tool/impl/ContextEnumerator.java`:50 |
| [21](bugs/21-simulate-liveness-eaaction-false-positive/) | `LiveCheck1` omits `EAAction` edge check in simulation (`tlc -simulate` exits `13` on LTL tautologies!) | Simulation | `tlc2/tool/liveness/LiveCheck1.java`:568-760, 883-910 |
| [23](bugs/23-cdot-action-composition-soundness/) | `OPCODE_cdot` (`\cdot`) passes outer `acts` to `args[0]` and leaks `s0` via `s0.copyWith(s1)` (`exit 0` FN & bogus deadlock!) | BFS (`Tool.cdot=true`) | `tlc2/tool/impl/Tool.java`:1499-1513, 3376-3378 |
| [25](bugs/25-oplambdavalue-drops-primed-enabled-instance/) | `OpLambdaValue.eval` drops `EvalControl.Primed`, breaking `Context.branch` cutoff in `ENABLED` + `INSTANCE` (`exit 0` FN!) | BFS | `tlc2/value/impl/OpLambdaValue.java`:130-131, `tlc2/tool/impl/Tool.java`:1888-2736 |
| [26](bugs/26-simulate-livecheck1-drops-stuttering-and-suffix/) | `LiveCheck1.constructBEGraph` drops step-0 stuttering & truncates revisit suffixes (`tlc -simulate` exits `0` on violated `Prop`!) | Simulation | `tlc2/tool/liveness/LiveCheck1.java`:163-239, `SimulationWorker.java`:777-804 |
| [27](bugs/27-simulate-experimental-liveness-drops-terminal-stutter/) | `LiveCheck.checkTrace` (`Simulator.experimentalLiveness=true`) omits terminal stuttering (`exit 0` on violated `Prop`!) | Simulation (Exp) | `tlc2/tool/liveness/LiveCheck.java`:348-388 |
| [28](bugs/28-flat-primed-fcn-apply-evaluates-unprimed/) | Flat `([i \in S \|-> e])'[k]` in `Next` / `ENABLED` discards `FcnLambdaValue.state` (`exit 0` FN in BFS/DFID/Sim!) | BFS / DFID / Sim | `tlc2/tool/impl/Tool.java`:1263-1273, 2736, 3230-3242 |
| [29](bugs/29-dfid-skips-postcondition-and-nonext/) | `DFIDModelChecker` silently skips `POSTCONDITION` (`exit 0` FN) and `actions.length == 0` queue check | DFID | `tlc2/tool/DFIDModelChecker.java`:135-141, 170-185 |
| [30](bugs/30-simulate-constraint-false-deadlock/) | `SimulationWorker` reports false-positive `Deadlock reached` (`exit 11`) when `CONSTRAINT`/`ACTION_CONSTRAINT` prunes all successors | Simulation | `tlc2/tool/SimulationWorker.java`:616-619, 692-696 |

---

## 2. SANY Level-Check Unsoundness

Bugs where SANY fails to reject level-incorrect TLA+ expressions (double priming, stuttering-sensitive temporal formulas, temporal instantiation in `ASSUME`, or temporal formulas in `[A]_v`), causing TLC either to accept illegal specs silently (`exit 0`) or crash at evaluation time.

| ID | Summary | Root Cause (`tlatools/org.lamport.tlatools/src/...`) |
| --- | --- | --- |
| [09](bugs/09-sany-temporal-box-diamond-bypass/) | `[]` / `<>` action-level check bypassed by `LET` and `LABEL` (`tlc` silently accepts `[]<>(LET ...)`) | `tla2sany/semantic/OpApplNode.java`:1041-1072 |
| [10](bugs/10-sany-except-at-selector-level/) | `AtNode.levelCheck` ignores `EXCEPT` selector level, accepting `@'` and `UNCHANGED @` | `tla2sany/semantic/AtNode.java`:84-122 |
| [11](bugs/11-sany-assume-constant-temporal-inst/) | `AssumeNode.levelCheck` dead code allows `INSTANCE ... WITH C <- [](x = 0)` for `ASSUME C` | `tla2sany/semantic/AssumeNode.java`:104-128 |
| [12](bugs/12-sany-higher-order-lambda-let-level/) | Higher-order level constraints dropped through `LAMBDA` / `LET` wrappers, crashing TLC at runtime | `tla2sany/semantic/OpApplNode.java`:540-938, `OpDefNode.java`:1079-1176 |

---

## 3. Liveness Counterexample Corruption, Spec Rejection, & Crashes

Bugs in liveness lasso reconstruction (`bfsPostFix`, `dfsPostFix`, simulation `StateTraceResolver`), `SpecProcessor`, and temporal formula translation that emit non-violating counterexamples, blame satisfied properties, crash with `AssertionError` under `-ea`, or reject valid specifications.

| ID | Summary | Mode | Root Cause (`tlatools/org.lamport.tlatools/src/...`) |
| --- | --- | --- | --- |
| [13](bugs/13-liveness-dfspostfix-bogus-trace/) | `LiveWorker.dfsPostFix` backtrack loop ignores `EAAction` (prints non-violating lasso; `AssertionError` w/ `-ea`) | BFS Liveness | `tlc2/tool/liveness/LiveWorker.java`:1197-1265 |
| [14](bugs/14-liveness-bfspostfix-ignores-tidx/) | `LiveWorker.bfsPostFix` ignores `tidx` (prints non-violating lasso with 0 fairness; `AssertionError` w/ `-ea`) | BFS Liveness | `tlc2/tool/liveness/LiveWorker.java`:1022-1118 |
| [15](bugs/15-liveness-disj-dnf-mixed-level/) | `LNDisj.toDNF` merges `[]<>Action \/ []<>Temporal` into invalid mixed `[]<>(Action \/ Temporal)` | Liveness | `tlc2/tool/liveness/LNDisj.java`:186-218, `Liveness.java`:990-1007 |
| [16](bugs/16-liveness-lazy-temporal-param/) | `Liveness.astToLiveAppl` fails to unwrap `LazyValue` bound to temporal operator parameters | Liveness | `tlc2/tool/liveness/Liveness.java`:190-301 |
| [22](bugs/22-simulate-liveness-statetrace-misattr/) | `LiveCheck1$StateTraceResolver` ignores `fp`, printing impossible transitions and blaming satisfied properties | Simulation | `tlc2/tool/liveness/LiveCheck1.java`:639-717, 1054-1073 |
| [24](bugs/24-specprocessor-subs-empty-instance-with/) | `SpecProcessor` `subs.isEmpty()` check rejects valid parameterized wrappers inside `INSTANCE ... WITH` | SpecProcessor | `tlc2/tool/impl/SpecProcessor.java`:1160, 1493 |

---

## 4. Standard-Module & Evaluation Bugs

Bugs in Java module overrides (`Naturals`, `TLC`, `Json`, `Bags`) that violate module axioms, break value extensionality (`x = y => f(x) = f(y)`), overflow silently, or throw unhandled `NullPointerException`s.

| ID | Summary | Root Cause (`tlatools/org.lamport.tlatools/src/...`) |
| --- | --- | --- |
| [17](bugs/17-naturals-divide-floor-overflow/) | `Naturals.Divide` gives wrong floor division for negatives & wraps `MIN_INT \div -1` (masked unless `-noGenerateSpecTE`) | `tlc2/module/Naturals.java`:167-179 |
| [18](bugs/18-tlc-tostring-unnormalized/) | `TLC!ToString` omits `deepNormalize()`, breaking `x = y => ToString(x) = ToString(y)` and `/\` order independence | `tlc2/module/TLC.java`:104-107, `RecordValue.java`:781-797 |
| [19](bugs/19-json-module-record-array-object/) | `Json` overrides fail to normalize records, use 0-indexed tuple keys, and swap arrays/objects | `tlc2/module/Json.java`:337-431 |
| [20](bugs/20-bags-module-npe-union-sqsubseteq/) | `Bags.java` NPE in `BagIn`/`CopiesIn`, `BagUnion` singleton bypass, `\sqsubseteq` domain & overflow bugs | `tlc2/module/Bags.java`:120-373 |
