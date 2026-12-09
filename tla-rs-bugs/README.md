# `tla-rs` Bug Reproductions (`v0.24.11`)

Self-contained minimal reproductions for **38 bug directories covering all 39 confirmed bug reports** in `tla-rs` (`fabracht/tla-rs` `v0.24.11`, commit `cdfc1e97ff49db817b0da4d3bdcf9f585394541c`, verified against `tlc` as TLA+ ground truth).

> Note: Bugs `05` (`InnerP`/`OuterP` + `PrimeBoundCapture`) and `07` (`CombCardBug` + `CardNeg32Min`) each consolidate two closely related confirmed bug reports sharing the same root cause, so these 38 directories cover all 39 confirmed `tla-rs` bug reports.

## Quick Start

Requires `tla` (`tla-rs`) on `$PATH` (or set `TLA=/path/to/tla`).

```bash
# Run all 38 bug reproductions in isolated temp directories:
./repro.sh

# Run specific bugs or filter by substring:
./repro.sh 01
./repro.sh 05 07 14
./repro.sh -v sweep
```

---

## 1. Soundness Bugs (False Negatives, Unsound Acceptance, & `--sweep` Silent `exit 0`)

Bugs where `tla-rs` silently misses violated invariants or temporal properties (`exit 0` / *"No errors found"*), accepts level-unsound expressions or leaked `LOCAL` definitions, or suppresses failing exit codes under `--sweep`.

| ID | Summary | Notes vs TLC | Root Cause (`src/...`) |
| --- | --- | --- | --- |
| [01](bugs/01-tuple-binder-arity-type/) | Tuple binder destructuring omits arity & tuple-type checks (`exit 0` on all 6 invariants!) | Broader than TLC `08` | `src/parser/primary.rs`:67-87, `src/eval/core.rs`:1110-1123 |
| [02](bugs/02-double-prime-accepted/) | Double priming `(x')'`, `Op(x')`, `UNCHANGED x'` accepted & collapsed | Shares rule w/ TLC `12` | `src/parser/expr.rs`:960, `src/substitution.rs`:108, 260-280 |
| [03](bugs/03-sortseq-swallows-comparator-error/) | `SortSeq` silently swallows comparator `EvalError` (`a \div 0` -> `exit 0`) | Unique to `tla-rs` | `src/eval/core.rs`:1297-1324 |
| [04](bugs/04-let-dynamic-var-capture/) | `LET` operator/fn definitions dynamically capture caller params (`exit 0` FN) | Unique to `tla-rs` | `src/eval/core.rs`:859-891, 1638-1657 |
| [05](bugs/05-prime-expr-bound-var-capture/) | `prime_expr` primes bound variables across `SetFilter`/quantifiers (`exit 0` FN) | Unique to `tla-rs` | `src/substitution.rs`:102-255, `src/eval/core.rs`:652-659 |
| [06](bugs/06-partial-prime-mutates-unprimed/) | `walk`/`inference` silently preserve unprimed indices on `Next == f'[1] = 99` (`exit 0`) | Unique to `tla-rs` | `src/eval/walk.rs`:839-847, `src/eval/candidates.rs`:105, 196 |
| [07](bugs/07-cardinality-subset-signed-bound/) | `Cardinality` on `SUBSET` casts negative bounds to `usize` & saturates `< 0` (`exit 0` FN) | Unique to `tla-rs` | `src/eval/combinatorics.rs`:70-126, 168-177 |
| [08](bugs/08-unnamed-instance-var-capture/) | Unnamed `INSTANCE WITH` performs capture-prone substitution (`exit 0` FN) | Unique to `tla-rs` | `src/modules.rs`:795-814 |
| [09](bugs/09-assume-extends-ignored/) | `ASSUME FALSE` inside `EXTENDS` modules silently ignored (`exit 0`) | Unique to `tla-rs` | `src/checker.rs`:416-464, `src/modules.rs`:391-424 |
| [10](bugs/10-local-defs-and-instances-leak/) | `LOCAL` defs and `LOCAL` named `INSTANCE`s leak across `EXTENDS` (`exit 0`) | Unique to `tla-rs` | `src/parser/spec.rs`:94-106, `src/parser/lexing.rs`:245-260, 336-360 |
| [11](bugs/11-disjunctive-fairness-conjunctive/) | `collect_temporal` turns `WF_x(B) \/ WF_x(A)` into conjunction (`exit 0` FN) | Unique to `tla-rs` | `src/ast.rs`:605-680 (lines 631-634) |
| [12](bugs/12-nocfg-spec-drops-temporal/) | No-cfg `*Spec --check-liveness` drops negated/implication conjuncts (`exit 0` FN) | Unique to `tla-rs` | `src/parser/spec.rs`:171-175, 459-484, `src/ast.rs`:605-680 |
| [13](bugs/13-setmap-in-misparsed-as-setfilter/) | Set map `{(k \in S) : k \in T}` misparsed as `SetFilter` (`exit 0` FN) | Unique to `tla-rs` | `src/parser/primary.rs`:352-394 |
| [14](bugs/14-sweep-silent-exit-zero/) | `--sweep` silently exits `0` on invariant, liveness, deadlock, and limit failures | Unique to `tla-rs` | `src/main.rs`:161-176, 246-290 |

---

## 2. Wrong Evaluation, False Positives, & Trace Corruption

Bugs where `tla-rs` computes incorrect values, drops parameterized fairness, reports false positives on valid refinements, or prints invalid counterexample traces.

| ID | Summary | Notes vs TLC | Root Cause (`src/...`) |
| --- | --- | --- | --- |
| [15](bugs/15-bags-sqsubseteq-zero-and-overflow/) | `Bags` `\sqsubseteq`/`BagIn` zero-count mismatch + unchecked `i64` wrap overflow | Same zero-count as TLC `20`; unique overflow | `src/eval/core.rs`:1417-1613 |
| [16](bugs/16-proper-subset-symbolic-equal/) | `ProperSubset` (`\subset`) returns `TRUE` on equal symbolic/structural sets | Unique to `tla-rs` | `src/eval/core.rs`:568-584 |
| [17](bugs/17-resolve-spec-drops-param-fairness/) | `resolve_specification` passes un-inlined AST to `collect_temporal`, dropping `WF` | Unique to `tla-rs` | `src/config.rs`:1350-1373 |
| [18](bugs/18-qualified-call-by-name-capture/) | `is_operator_reference` treats 0-arg `QualifiedCall` as call-by-name (`TLCSet` & capture) | Unique to `tla-rs` | `src/eval/ast_utils.rs`:230-243, `src/eval/core.rs`:859-864 |
| [19](bugs/19-symmetry-trace-violates-next/) | Counterexample trace under `SYMMETRY` prints canonical states violating `Next` | Unique to `tla-rs` | `src/checker.rs`:1217, 1233-1252, 1684 |
| [20](bugs/20-operator-precedence-mismatches/) | Operator precedence mismatches (`-2^2 = 4`, `\cup` vs `\X`, `1..2 \cup 3..4` parse err) | Unique to `tla-rs` | `src/parser/expr.rs`:445-625 |
| [21](bugs/21-refinement-ignores-abs-subscript/) | `--check-refinement` ignores `Abs!Spec`'s `[][Next]_v` subscript | Unique to `tla-rs` | `src/refinement.rs`:80-213 |

---

## 3. Wrong Rejections, Config/Module Omissions, & Runtime Crashes

Valid TLA+ specifications, `.cfg` overrides, and standard-module invocations rejected or crashed by `tla-rs`, plus unbounded `stacker` OOM panic on cyclic recursion.

| ID | Summary | Notes vs TLC | Root Cause (`src/...`) |
| --- | --- | --- | --- |
| [22](bugs/22-prime-recursive-let-function/) | Priming recursive `LET` function primes self-calls into `F'`, dropping primed vars | Unique to `tla-rs` | `src/parser/expr.rs`:1094-1099, `src/eval/core.rs`:125-175 |
| [23](bugs/23-except-out-of-domain-errors/) | Out-of-domain `EXCEPT` on functions/sequences/records errors instead of no-op | Unique to `tla-rs` | `src/eval/core.rs`:963-994, `src/eval/helpers.rs`:513-576 |
| [24](bugs/24-qualified-call-temporal-init-crash/) | `QualifiedCall` (`I!Prop`, `I!Fair`) ignored by temporal extraction (`Init` crash) | Unique to `tla-rs` | `src/ast.rs`:605-729, 942-949 |
| [25](bugs/25-qualified-call-higher-order-arg/) | `QualifiedCall` omits higher-order operator check (`M!Apply(Inc, 5)`) | Unique to `tla-rs` | `src/eval/core.rs`:1789-1806, 1861-1870 |
| [26](bugs/26-param-instance-nested-instance/) | Parameterized `INSTANCE` fails to resolve nested named `INSTANCE` | Unique to `tla-rs` | `src/checker.rs`:671-684, `src/modules.rs`:891-1008 |
| [27](bugs/27-cfg-constant-subst-builtin-set/) | Config `CONSTANT Name <- BuiltinSet` (`Nat`/`BOOLEAN`) rejected | Unique to `tla-rs` | `src/config.rs`:949-964, `src/checker.rs`:524-546 |
| [28](bugs/28-stdlib-named-op-requires-lambda/) | `SelectSeq` and `BagOfAll` reject named 1-arg operators, requiring literal `LAMBDA` | Unique to `tla-rs` | `src/eval/core.rs`:1191-1217, 1566-1604 |
| [29](bugs/29-cyclic-recursive-fcn-oom-panic/) | Cyclic recursive function triggers unbounded `stacker` mmap growth / OOM panic | Unique to `tla-rs` | `src/eval/recursive.rs`:235-281, `src/eval/core.rs`:27-32 |
| [30](bugs/30-cfg-specification-named-instance/) | `SPECIFICATION` fails when referencing named `INSTANCE` definition `M!SpecDirect` | Unique to `tla-rs` | `src/config.rs`:1329-1391, `src/main.rs`:944 |
| [31](bugs/31-implies-in-init-next-enabled/) | Action/`Init`/`ENABLED` evaluator fails on `=>` containing variable bindings | Unique to `tla-rs` | `src/eval/walk.rs`:346-468, `src/eval/init.rs`:89-143 |
| [32](bugs/32-prime-nonrec-param-let/) | Prime distribution/substitution corrupts non-recursive parameterized `LET F(a) == ...` | Unique to `tla-rs` | `src/parser/expr.rs`:1094-1147, `src/substitution.rs`:167, 234 |
| [33](bugs/33-parse-subscript-qualified-ident/) | `parse_subscript` rejects qualified subscripts `I!w` in `[][A]_I!w` and `WF_I!w(A)` | Unique to `tla-rs` | `src/parser/primary.rs`:653-658 |
| [34](bugs/34-parse-unchanged-nested-parens/) | `parse_unchanged` rejects nested tuple `UNCHANGED << <<x>>, y >>` and `(<<x, y>>)` | Unique to `tla-rs` | `src/parser/primary.rs`:702-763 |
| [35](bugs/35-cfg-override-op-builtin/) | Config operator override `CONSTANT Op <- BuiltinOp` (`Len`) rejected | Unique to `tla-rs` | `src/config.rs`:799-839 |
| [36](bugs/36-cfg-constant-higher-order-override/) | `CONSTANT Op(_, _)` higher-order operator override in `.cfg` rejected | Unique to `tla-rs` | `src/parser/spec.rs`:535-551, `src/config.rs`:785-789 |
| [37](bugs/37-wf-sf-diamond-action-crash/) | `WF_v(<<A>>_v)` and `SF_v(<<A>>_v)` crash fairness evaluation | Unique to `tla-rs` | `src/liveness.rs`:164-242, `src/eval/core.rs`:1734-1736 |
| [38](bugs/38-enabled-in-init-undefined-var/) | `ENABLED Act` in `Init` fails with undefined variable even when `Act` reads no unprimed vars | Unique to `tla-rs` | `src/eval/core.rs`:1738-1761 |
