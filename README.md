# TLA+ / TLC / SANY / PlusCal Bug Reproductions

Self-contained minimal reproductions for **40 confirmed bugs** (correctness, soundness, liveness, SANY level checking, PlusCal compilation, and standard-module/evaluation bugs) in the TLA+ tools (`tlatools/org.lamport.tlatools/src/...`).

See also [`tla-rs-bugs/`](tla-rs-bugs/) for **51 bug directories covering 52 confirmed upstream bug reports** in `fabracht/tla-rs` (with empirical verification across `v0.24.11`, released `v0.24.12`, unreleased upstream `main @ c58cb4fb`, and our local fuzzing fork `b070151`).

## Quick Start

Requires `tlc` on `$PATH` (or set `TLC=/path/to/tlc`). Optional: `tla2sany` and `pcal` on `$PATH` enable additional standalone checks, though every bug below is reproducible using `tlc` alone.

```bash
# Run all 40 bug reproductions in isolated temp directories (122 checks w/ sany+pcal):
./repro.sh

# Run specific bugs or filter by substring:
./repro.sh 01
./repro.sh 01 25 28 39 40
./repro.sh -v simulate
```

---

## Upstream Fix & Rollout Status (Empirically Verified 2026-12-13)

All 40 bugs (`122` sub-checks) were empirically tested against both pinned baseline `40a7882d69f4` (`2026-12-01`) and upstream `tlaplus/tlaplus` `master` (`5b5eae3bba8d`, `2026-12-13`):

| Channel / Artifact | Revision / Date | Rollout of Submitted Fixes (`5073dc59` / PR `#1518`) | Suite Result (`122` checks) |
| --- | --- | --- | --- |
| **Upstream `master`** | `5b5eae3bba8d` (`2026-12-13`) | **Contains `5073dc59`** (`2026-12-03`, fixes **#1515**): **Bug 01 fully fixed**, **Bug 03 3/4 fixed** | `116/122` reproduce, `6/122` fixed (`38/40` full repro, `1` partial, `1` fixed) |
| **GitHub `v1.8.0` (prerelease) & `rolling` (prerelease)** | `5b5eae3bba8d` (`2026-12-13T19:00:36Z`, `sha256: a44d1d017b5f...`) | **Rolled out** (identical `tla2tools.jar`; first daily tag with fix: `2026.12.03.193208`) | Same as `master`: `116/122` reproduce, `6/122` fixed |
| **Latest stable GitHub release (`v1.7.4`)** | `5a47802b` (`2024-08-05`) | **NOT rolled out** (`5073dc59` post-dates `v1.7.4`) | `01` & `03` still reproduce |
| **Maven Central** | N/A | **Not published** (`tla2tools` is distributed via GitHub Releases / nightly tags only) | N/A |
| **Pinned baseline (`40a7882d`)** | `40a7882d69f4` (`2026-12-01`) | **Pre-fix baseline** (18 commits behind `master`; missing `5073dc59`) | **`122/122` reproduce** (`40/40` bugs; Bug `01` was independently rediscovered 3× organically by FuzzTLA!) |

### Summary of Submitted Fixes & Pending PRs
- **Merged & rolled out to `v1.8.0` prerelease / `rolling` (NOT in `v1.7.4` or pinned baseline `40a7882d`):**
  - **[01](bugs/01-fcn-lambda-except-eval/)** — **FULLY FIXED** (`0/3` repro on `5b5eae3b`) by commit `5073dc59fc5b` (PR `#1518`, merged `2026-12-03`, fixes `#1515`).
  - **[03](bugs/03-liveness-fcn-lambda-except/)** — **PARTIALLY FIXED** (`3/4` fixed by `5073dc59`; `Min16_PropCrash` `getFcnContext()` discard **still reproduces**).
- **Open unmerged PRs (NOT on `master`, NOT rolled out anywhere):**
  - **[03](bugs/03-liveness-fcn-lambda-except/)** (remaining `getFcnContext()` discard, `#1534`) & **[28](bugs/28-flat-primed-fcn-apply-evaluates-unprimed/)** (`#1532`) — open PR `#1545` (`2026-12-11`).
  - **[07](bugs/07-multiarg-fcn-arity-check/)** & **[08](bugs/08-set-comprehension-tuple-arity/)** — partial open PR `#1543` (`2026-12-10`).
  - **[10](bugs/10-sany-except-at-selector-level/)** (`#1521`) — open PR `#1546` (`2026-12-12`, TLC startup check only; does not fix standalone SANY `AtNode.levelCheck`).
- **Open issues without PRs:** **[06](bugs/06-liveness-checkpoint-recovery-drops-queued/)** (`#1527`), **[09](bugs/09-sany-temporal-box-diamond-bypass/)** (related `#1160`), **[29](bugs/29-dfid-skips-postcondition-and-nonext/)** (`#1522`), **[31](bugs/31-fp64-string-utf16-high-byte-collision/)** (`#1538` / `#1076`), **[40](bugs/40-next-state-disj-no-short-circuit/)** (related `#1168`).
- **All remaining 30 bugs:** Unfixed on `master` (`5b5eae3b`), no merged or pending fix PRs.

---

## 1. TLC Soundness Bugs (False Negatives, Bogus Transitions, & False Positives)

Bugs where TLC silently misses property violations (`exit 0` / *"No error has been found"* on violated safety or liveness specs), takes impossible transitions, or reports false positives on tautologies/valid specs.

| ID | Summary | Mode | Root Cause (`tlatools/org.lamport.tlatools/src/...`) | Upstream Status (2026-12-13) |
| --- | --- | --- | --- | --- |
| [01](bugs/01-fcn-lambda-except-eval/) | `OPCODE_fa` ignores `FcnLambdaValue.excepts` in `Next`, `Init`, and `ENABLED` (`exit 0` on violated `Inv`!) *(also hit 3× organically by FuzzTLA on `40a7882d`)* | BFS | `tlc2/tool/impl/Tool.java`:727-738, 1263-1273, 3230-3242 | **FIXED** `5073dc59` (PR `#1518`/`#1515`); in `v1.8.0` pre/`rolling` (`>=2026.12.03`); **not in `v1.7.4` or baseline `40a7882d`** |
| [02](bugs/02-lazy-value-enabled-instance/) | `LazyValue` cache ignores `TLCStateFun` bindings in `ENABLED` + `INSTANCE` (`exit 0` on violated `Inv`!) | BFS | `tlc2/value/impl/LazyValue.java`:169-170, `tlc2/tool/TLCState.java`:275-284 | Unfixed on `master` (`5b5eae3b`) |
| [03](bugs/03-liveness-fcn-lambda-except/) | `Liveness` `OPCODE_fa` drops `FcnLambdaValue.excepts` and discards `getFcnContext()` (`exit 0` on violated `~>` / `<>`!) | Liveness | `tlc2/tool/liveness/Liveness.java`:396-420 | **PARTIAL**: `excepts` (3/4) **FIXED** `5073dc59` (in `v1.8.0` pre/`rolling`, not `v1.7.4`/`40a7882d`); `getFcnContext()` (1/4) **still repros** (open PR `#1545`, `#1534`) |
| [04](bugs/04-pluscal-tail-call-param-clobber/) | PlusCal `ExplodeCallReturn` drops caller procedure parameters on tail call (`exit 0` on violated `INVARIANT`!) | PlusCal + TLC | `pcal/PcalTranslate.java`:1338-1418 | Unfixed on `master` (`5b5eae3b`) |
| [05](bugs/05-dfid-checkpoint-recovery-drops-init/) | `DFIDModelChecker` `-recover` drops all initial states (`exit 0` on violated `Inv`!) | DFID + Recover | `tlc2/tool/DFIDModelChecker.java`:87-96, 298-303, `DFIDWorker.java`:51-188 | Unfixed on `master` (`5b5eae3b`) |
| [06](bugs/06-liveness-checkpoint-recovery-drops-queued/) | `TableauDiskGraph` `-recover` drops queued `UNDONE` states (`exit 0` on violated `~>`!) | Liveness + Recover | `tlc2/tool/liveness/AbstractDiskGraph.java`:520-550, `TableauDiskGraph.java`:106-230 | Unfixed on `master` (`5b5eae3b`); open issue `#1527` |
| [07](bugs/07-multiarg-fcn-arity-check/) | Multi-arg function & `EXCEPT` omit tuple arity check (bogus `Next`, false `ENABLED`, silent out-of-domain eval) | BFS | `tlc2/tool/impl/Tool.java`:4022-4064, `tlc2/value/impl/FcnLambdaValue.java`:201-363 | Unfixed on `master` (`5b5eae3b`); partial open PR `#1543` |
| [08](bugs/08-set-comprehension-tuple-arity/) | Unchecked tuple cast & missing arity check in `{<<a, b>> \in S : P}` and `ContextEnumerator` | BFS | `tlc2/tool/impl/Tool.java`:2480-2496, `tlc2/tool/impl/ContextEnumerator.java`:50 | Unfixed on `master` (`5b5eae3b`); partial open PR `#1543` |
| [21](bugs/21-simulate-liveness-eaaction-false-positive/) | `LiveCheck1` omits `EAAction` edge check in simulation (`tlc -simulate` exits `13` on LTL tautologies!) | Simulation | `tlc2/tool/liveness/LiveCheck1.java`:568-760, 883-910 | Unfixed on `master` (`5b5eae3b`) |
| [23](bugs/23-cdot-action-composition-soundness/) | `OPCODE_cdot` (`\cdot`) passes outer `acts` to `args[0]` and leaks `s0` via `s0.copyWith(s1)` (`exit 0` FN & bogus deadlock!) | BFS (`Tool.cdot=true`) | `tlc2/tool/impl/Tool.java`:1499-1513, 3376-3378 | Unfixed on `master` (`5b5eae3b`) |
| [25](bugs/25-oplambdavalue-drops-primed-enabled-instance/) | `OpLambdaValue.eval` drops `EvalControl.Primed`, breaking `Context.branch` cutoff in `ENABLED` + `INSTANCE` (`exit 0` FN!) | BFS | `tlc2/value/impl/OpLambdaValue.java`:130-131, `tlc2/tool/impl/Tool.java`:1888-2736 | Unfixed on `master` (`5b5eae3b`) |
| [26](bugs/26-simulate-livecheck1-drops-stuttering-and-suffix/) | `LiveCheck1.constructBEGraph` drops step-0 stuttering & truncates revisit suffixes (`tlc -simulate` exits `0` on violated `Prop`!) | Simulation | `tlc2/tool/liveness/LiveCheck1.java`:163-239, `SimulationWorker.java`:777-804 | Unfixed on `master` (`5b5eae3b`) |
| [27](bugs/27-simulate-experimental-liveness-drops-terminal-stutter/) | `LiveCheck.checkTrace` (`Simulator.experimentalLiveness=true`) omits terminal stuttering (`exit 0` on violated `Prop`!) | Simulation (Exp) | `tlc2/tool/liveness/LiveCheck.java`:348-388 | Unfixed on `master` (`5b5eae3b`) |
| [28](bugs/28-flat-primed-fcn-apply-evaluates-unprimed/) | Flat `([i \in S \|-> e])'[k]` in `Next` / `ENABLED` discards `FcnLambdaValue.state` (`exit 0` FN in BFS/DFID/Sim!) | BFS / DFID / Sim | `tlc2/tool/impl/Tool.java`:1263-1273, 2736, 3230-3242 | Unfixed on `master` (`5b5eae3b`); open issue `#1532` + open PR `#1545` |
| [29](bugs/29-dfid-skips-postcondition-and-nonext/) | `DFIDModelChecker` silently skips `POSTCONDITION` (`exit 0` FN) and `actions.length == 0` queue check | DFID | `tlc2/tool/DFIDModelChecker.java`:135-141, 170-185 | Unfixed on `master` (`5b5eae3b`); open issue `#1522` |
| [30](bugs/30-simulate-constraint-false-deadlock/) | `SimulationWorker` reports false-positive `Deadlock reached` (`exit 11`) when `CONSTRAINT`/`ACTION_CONSTRAINT` prunes all successors | Simulation | `tlc2/tool/SimulationWorker.java`:616-619, 692-696 | Unfixed on `master` (`5b5eae3b`) |
| [31](bugs/31-fp64-string-utf16-high-byte-collision/) | `FP64.Extend(long, String)` drops high UTF-16 byte (`& 0xFF`), colliding `"A"` and `"Ł"` (`exit 0` FN!) | BFS | `tlc2/util/FP64.java`:61-82, `StringValue.java`:192-197 | Unfixed on `master` (`5b5eae3b`); open issue `#1538` / `#1076` |
| [32](bugs/32-liveness-view-symm-drops-fair-edge/) | `TableauLiveChecker.addNextState` drops fair action edges under bisimilar `VIEW` / `SYMMETRY` (`exit 0` FN!) | BFS Liveness | `tlc2/tool/liveness/LiveCheck.java`:758-760, 880-970, `GraphNode.java`:241-268 | Unfixed on `master` (`5b5eae3b`) |

---

## 2. SANY Level-Check Unsoundness

Bugs where SANY fails to reject level-incorrect TLA+ expressions (double priming, stuttering-sensitive temporal formulas, temporal instantiation in `ASSUME`, or temporal formulas in `[A]_v`), causing TLC either to accept illegal specs silently (`exit 0`) or crash at evaluation time.

| ID | Summary | Root Cause (`tlatools/org.lamport.tlatools/src/...`) | Upstream Status (2026-12-13) |
| --- | --- | --- | --- |
| [09](bugs/09-sany-temporal-box-diamond-bypass/) | `[]` / `<>` action-level check bypassed by `LET` and `LABEL` (`tlc` silently accepts `[]<>(LET ...)`) | `tla2sany/semantic/OpApplNode.java`:1041-1072 | Unfixed on `master` (`5b5eae3b`); related issue `#1160` |
| [10](bugs/10-sany-except-at-selector-level/) | `AtNode.levelCheck` ignores `EXCEPT` selector level, accepting `@'` and `UNCHANGED @` | `tla2sany/semantic/AtNode.java`:84-122 | Unfixed on `master` (`5b5eae3b`); open `#1521` + open PR `#1546` (TLC-only) |
| [11](bugs/11-sany-assume-constant-temporal-inst/) | `AssumeNode.levelCheck` dead code allows `INSTANCE ... WITH C <- [](x = 0)` for `ASSUME C` | `tla2sany/semantic/AssumeNode.java`:104-128 | Unfixed on `master` (`5b5eae3b`) |
| [12](bugs/12-sany-higher-order-lambda-let-level/) | Higher-order level constraints dropped through `LAMBDA` / `LET` wrappers, crashing TLC at runtime | `tla2sany/semantic/OpApplNode.java`:540-938, `OpDefNode.java`:1079-1176 | Unfixed on `master` (`5b5eae3b`) |
| [33](bugs/33-sany-thm-assump-level-weights-typo/) | `ThmOrAssumpDefNode.levelCheck` typo `weights[i] = weights[i]` skips level checks on `INSTANCE` theorems/assumptions | `tla2sany/semantic/ThmOrAssumpDefNode.java`:438, 455-459 | Unfixed on `master` (`5b5eae3b`) |

---

## 3. Liveness Counterexample Corruption, Spec Rejection, & Crashes

Bugs in liveness lasso reconstruction (`bfsPostFix`, `dfsPostFix`, simulation `StateTraceResolver`), `SpecProcessor`, temporal formula translation, and `SYMMETRY` validation that emit non-violating counterexamples, blame satisfied properties, crash with `AssertionError`/JVM exceptions, or reject valid specifications.

| ID | Summary | Mode | Root Cause (`tlatools/org.lamport.tlatools/src/...`) | Upstream Status (2026-12-13) |
| --- | --- | --- | --- | --- |
| [13](bugs/13-liveness-dfspostfix-bogus-trace/) | `LiveWorker.dfsPostFix` backtrack loop ignores `EAAction` (prints non-violating lasso; `AssertionError` w/ `-ea`) | BFS Liveness | `tlc2/tool/liveness/LiveWorker.java`:1197-1265 | Unfixed on `master` (`5b5eae3b`) |
| [14](bugs/14-liveness-bfspostfix-ignores-tidx/) | `LiveWorker.bfsPostFix` ignores `tidx` (prints non-violating lasso with 0 fairness; `AssertionError` w/ `-ea`) | BFS Liveness | `tlc2/tool/liveness/LiveWorker.java`:1022-1118 | Unfixed on `master` (`5b5eae3b`) |
| [15](bugs/15-liveness-disj-dnf-mixed-level/) | `LNDisj.toDNF` merges `[]<>Action \/ []<>Temporal` into invalid mixed `[]<>(Action \/ Temporal)` | Liveness | `tlc2/tool/liveness/LNDisj.java`:186-218, `Liveness.java`:990-1007 | Unfixed on `master` (`5b5eae3b`) |
| [16](bugs/16-liveness-lazy-temporal-param/) | `Liveness.astToLiveAppl` fails to unwrap `LazyValue` bound to temporal operator parameters | Liveness | `tlc2/tool/liveness/Liveness.java`:190-301 | Unfixed on `master` (`5b5eae3b`) |
| [22](bugs/22-simulate-liveness-statetrace-misattr/) | `LiveCheck1$StateTraceResolver` ignores `fp`, printing impossible transitions and blaming satisfied properties | Simulation | `tlc2/tool/liveness/LiveCheck1.java`:639-717, 1054-1073 | Unfixed on `master` (`5b5eae3b`) |
| [24](bugs/24-specprocessor-subs-empty-instance-with/) | `SpecProcessor` `subs.isEmpty()` check rejects valid parameterized wrappers inside `INSTANCE ... WITH` | SpecProcessor | `tlc2/tool/impl/SpecProcessor.java`:1160, 1493 | Unfixed on `master` (`5b5eae3b`) |
| [34](bugs/34-liveness-printtrace-backwards-stuttering/) | `LiveWorker.printTrace` prints duplicate `State 4` and backwards `"State 3: Stuttering"` (repros cleanly w/ `-fp 0`) | BFS Liveness | `tlc2/tool/liveness/LiveWorker.java`:909-921, 958-1000, `LongVec.java`:184-189 | Unfixed on `master` (`5b5eae3b`) |
| [35](bugs/35-symmetry-getperms-classcast/) | `Tool.getSymmetryPerms` unchecked `(OpApplNode)` cast throws `ClassCastException` on `INSTANCE`/`LET`/label `SYMMETRY` | BFS (`SYMMETRY`) | `tlc2/tool/impl/Tool.java`:3861 | Unfixed on `master` (`5b5eae3b`) |
| [36](bugs/36-symmetry-empty-set-negative-cap/) | `MVPerms.permutationSubgroup` passes `-1` to `new Set(sz)` on empty `SYMMETRY {}` (`IllegalArgumentException`) | BFS (`SYMMETRY`) | `tlc2/tool/impl/Tool.java`:3866-3877, `MVPerms.java`:18-22 | Unfixed on `master` (`5b5eae3b`) |

---

## 4. Standard-Module & Evaluation Bugs

Bugs in Java module overrides (`Naturals`, `Sequences`, `TLC`, `Json`, `Bags`), higher-order operator lookup, and `Tool.java` expression evaluation that violate module axioms, break value extensionality (`x = y => f(x) = f(y)`), overflow silently, or crash at runtime.

| ID | Summary | Root Cause (`tlatools/org.lamport.tlatools/src/...`) | Upstream Status (2026-12-13) |
| --- | --- | --- | --- |
| [17](bugs/17-naturals-divide-floor-overflow/) | `Naturals.Divide` gives wrong floor division for negatives & wraps `MIN_INT \div -1` (masked unless `-noGenerateSpecTE`) | `tlc2/module/Naturals.java`:167-179 | Unfixed on `master` (`5b5eae3b`) |
| [18](bugs/18-tlc-tostring-unnormalized/) | `TLC!ToString` omits `deepNormalize()`, breaking `x = y => ToString(x) = ToString(y)` and `/\` order independence | `tlc2/module/TLC.java`:104-107, `RecordValue.java`:781-797 | Unfixed on `master` (`5b5eae3b`) |
| [19](bugs/19-json-module-record-array-object/) | `Json` overrides fail to normalize records, use 0-indexed tuple keys, and swap arrays/objects | `tlc2/module/Json.java`:337-431 | Unfixed on `master` (`5b5eae3b`) |
| [20](bugs/20-bags-module-npe-union-sqsubseteq/) | `Bags.java` NPE in `BagIn`/`CopiesIn`, `BagUnion` singleton bypass, `\sqsubseteq` domain & overflow bugs | `tlc2/module/Bags.java`:120-373 | Unfixed on `master` (`5b5eae3b`) |
| [37](bugs/37-sequences-seq-member-non-tuple-fcn/) | `Sequences.member` (`\in Seq(S)`) throws `EvalException` (`exit 75`) on non-`1..n` integer-domain functions | `tlc2/module/Sequences.java`:393-402 | Unfixed on `master` (`5b5eae3b`) |
| [38](bugs/38-symbol-lookup-arity-literal-op/) | `SymbolNodeValueLookupProvider.lookup` ignores `getArity() == 0`, breaking `BagOfAll` on literal-body `F(k) == 1` / `"a"` | `tlc2/tool/impl/SymbolNodeValueLookupProvider.java`:99-117, `SpecProcessor.java`:2050-2073 | Unfixed on `master` (`5b5eae3b`) |
| [39](bugs/39-domain-eager-fcn-body-eval/) | `OPCODE_domain` omits `EvalControl.KeepLazy`, eagerly evaluating finite `[i \in S \|-> e]` bodies (`exit 75` vs lazy `Nat`) *(FuzzTLA)* | `tlc2/tool/impl/Tool.java`:2377-2380, 2569-2577 | Unfixed on `master` (`5b5eae3b`) |
| [40](bugs/40-next-state-disj-no-short-circuit/) | `Tool.getNextStates` `OPCODE_lor` fails to short-circuit `\/` inside pure state/constant predicates in `Next` (`exit 75` vs `Inv` `exit 0`) *(FuzzTLA)* | `tlc2/tool/impl/Tool.java`:1198-1219, 2608-2615 | Unfixed on `master` (`5b5eae3b`); related `#1168` |
