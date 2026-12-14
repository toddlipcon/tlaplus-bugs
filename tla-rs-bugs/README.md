# `tla-rs` Bug Reproductions (`v0.24.11` – `v0.24.12` / `main`)

Self-contained minimal reproductions for **51 bug directories covering 52 confirmed upstream bug reports** in `tla-rs` (`fabracht/tla-rs`, baseline `v0.24.11` commit `cdfc1e97ff49db817b0da4d3bdcf9f585394541c`, verified against `tlc` as TLA+ ground truth and empirically checked against released `v0.24.12`, unreleased upstream `main @ c58cb4fb`, and our local fuzzing fork `b070151`).

> Note: Bugs `05` (`InnerP`/`OuterP` + `PrimeBoundCapture`) and `07` (`CombCardBug` + `CardNeg32Min`) each consolidate two closely related confirmed bug reports sharing the same root cause, so these 51 directories (`01`–`45` plus FuzzTLA upstream discoveries `46`–`51`) cover 52 confirmed upstream `tla-rs` bug reports.

## Quick Start

Requires `tla` (`tla-rs`) on `$PATH` (or set `TLA=/path/to/tla`).

```bash
# Run all 51 bug reproductions in isolated temp directories (88 sub-checks):
./repro.sh

# Run specific bugs or filter by substring:
./repro.sh 01
./repro.sh 46 47 48 49 50 51
./repro.sh -v sweep
```

---

## Upstream Fix & Rollout Status (Empirically Verified 2026-12-13)

All 51 bug directories (`88` sub-checks) were empirically run against published crates.io / GitHub release **`v0.24.12`**, unreleased upstream **`main`**, and our local fuzzing fork (`b070151`):

| Channel / Build | Revision / Date | Published / Status | Suite Result (`51` dirs / `88` sub-checks) |
| --- | --- | --- | --- |
| **Baseline `v0.24.11`** | `cdfc1e97` | Published (superseded) | `88/88` reproduce (`51/51` dirs) |
| **Latest Release `v0.24.12`** (crates.io **`tla-checker`** & GitHub Releases) | `4bc7c52f` (`2026-12-09`) | **Latest published release** *(note: `tla-rs` on crates.io is an unrelated `0.1.0` crate)* | **`87/88` reproduce, `1/88` fixed** — **`0/51` fully fixed**, **`1/51` partial (`34`)**, **`50/51` unfixed** |
| **Upstream `main` (`0.24.13`)** | `c58cb4fb` (`2026-12-12`) | **UNRELEASED** (21 commits ahead of `v0.24.12`; **NOT** on crates.io or GitHub Releases) | **`6/51` fully fixed** (`03, 37, 43*, 48, 49, 51`), **`4/51` partial** (`20, 28, 31, 34`), **`41/51` still reproduce 100%** *(72/88 true sub-checks repro; `repro.sh` prints 70/18 because `744a10a` changed `--continue` to stop at the 1st violated invariant per state on `07` & `16`, though all invariants of `07` & `16` still violate individually)* |
| **Local Fuzzing Fork** | `b070151` (23 clean commits atop `v0.24.11`) | Local fuzzing / patch series (all 23 commits regression-free; `802/802` tests pass) | Fixes `04, 23, 25, 34, 38, 43, 46, 47, 48, 49, 50` + partial `18, 20` |

### Summary of Submitted Upstream Fixes & Whether They Are Rolled Out
- **Rolled out in published `v0.24.12` (crates.io `tla-checker` / GitHub Releases):**
  - **[34](bugs/34-parse-unchanged-nested-parens/)** (partial, 1/2): `UNCHANGED (<<x, y>>)` fixed by `2677793` (PR `#426` / `#250`, `2026-12-09`); nested tuple `<< <<x>>, y >>` still unfixed (related `#357`).
- **Merged to upstream `main @ c58cb4fb` (`0.24.13`), NOT YET RELEASED (post-`v0.24.12`):**
  - **[03](bugs/03-sortseq-swallows-comparator-error/)** — **FIXED** by `b4439de` (PR `#388` / `#212`, `2026-12-11`).
  - **[20](bugs/20-operator-precedence-mismatches/)** — **PARTIAL**: `-2 ^ 2` fixed by `84dd738` (PR `#466`, `2026-12-12`); `\cup/\X` & `1..2 \cup 3..4` still unfixed.
  - **[28](bugs/28-stdlib-named-op-requires-lambda/)** — **PARTIAL**: `SelectSeq` fixed by `b4439de` (PR `#388` / `#212`, `2026-12-11`); `BagOfAll` still requires `LAMBDA`.
  - **[31](bugs/31-implies-in-init-next-enabled/)** — **PARTIAL (3/4)**: walk `Next`/`Init`/`ENABLED` fixed by `3d9db21` (PR `#453` / `#290`, `2026-12-10`); `TLA_ENGINE=inference` still fails (open `#464`).
  - **[37](bugs/37-wf-sf-diamond-action-crash/)** — **FIXED** by `74717cf` (PR `#452` / `#188`, `2026-12-11`).
  - **[43](bugs/43-eager-let-op-violates-call-by-name/)** — **FIXED for error-deferral** (`3/3` in `repro.sh`) by `0872114` (PR `#307` / `#296`, `2026-12-11`), *caveat*: still evaluates eagerly (unused `TLCSet` still mutates state on `main`, unlike TLC and local `f5c66f0`).
  - **[48](bugs/48-mod-accepts-nonpositive-divisor/)** — **FIXED** by `0498b20` (PR `#283` / `#189`, `2026-12-11`).
  - **[49](bugs/49-init-inv-checked-after-next-expansion/)** — **FIXED** by `744a10a` (PR `#449` / `#265`, `2026-12-10`).
  - **[51](bugs/51-init-disjunction-no-short-circuit/)** — **FIXED** by `0831f41` (PR `#339` / `#345`, `2026-12-11`).
- **Open upstream PRs (`#474`, `#481`):** Neither fixes any of the 41 remaining unfixed bugs.

---

## 1. Soundness Bugs (False Negatives, Unsound Acceptance, & `--sweep` Silent `exit 0`)

Bugs where `tla-rs` silently misses violated invariants or temporal properties (`exit 0` / *"No errors found"*), accepts level-unsound expressions or leaked `LOCAL` definitions, or suppresses failing exit codes under `--sweep`.

| ID | Summary | Notes vs TLC | Root Cause (`src/...`) | Upstream / Fork Status (2026-12-13) |
| --- | --- | --- | --- | --- |
| [01](bugs/01-tuple-binder-arity-type/) | Tuple binder destructuring omits arity & tuple-type checks (`exit 0` on all 6 invariants!) | Broader than TLC `08` | `src/parser/primary.rs`:67-87, `src/eval/core.rs`:1110-1123 | Unfixed (`v0.24.12` & `main`) |
| [02](bugs/02-double-prime-accepted/) | Double priming `(x')'`, `Op(x')`, `UNCHANGED x'` accepted & collapsed | Shares rule w/ TLC `12` | `src/parser/expr.rs`:960, `src/substitution.rs`:108, 260-280 | Unfixed (`v0.24.12` & `main`) |
| [03](bugs/03-sortseq-swallows-comparator-error/) | `SortSeq` silently swallows comparator `EvalError` (`a \div 0` -> `exit 0`) | Unique to `tla-rs` | `src/eval/core.rs`:1297-1324 | **FIXED on `main`** `b4439de` (PR `#388`/`#212`); **not released** (`v0.24.12` repros) |
| [04](bugs/04-let-dynamic-var-capture/) | `LET` operator/fn definitions dynamically capture caller params (`exit 0` FN) | Unique to `tla-rs` | `src/eval/core.rs`:859-891, 1638-1657 | Unfixed (`v0.24.12` & `main`); fixed in local fork `f5c66f0` |
| [05](bugs/05-prime-expr-bound-var-capture/) | `prime_expr` primes bound variables across `SetFilter`/quantifiers (`exit 0` FN) | Unique to `tla-rs` | `src/substitution.rs`:102-255, `src/eval/core.rs`:652-659 | Unfixed (`v0.24.12` & `main`) |
| [06](bugs/06-partial-prime-mutates-unprimed/) | `walk`/`inference` silently preserve unprimed indices on `Next == f'[1] = 99` (`exit 0`) | Unique to `tla-rs` | `src/eval/walk.rs`:839-847, `src/eval/candidates.rs`:105, 196 | Unfixed (`v0.24.12` & `main`) |
| [07](bugs/07-cardinality-subset-signed-bound/) | `Cardinality` on `SUBSET` casts negative bounds to `usize` & saturates `< 0` (`exit 0` FN) | Unique to `tla-rs` | `src/eval/combinatorics.rs`:70-126, 168-177 | Unfixed (`v0.24.12` & `main`; all 4 invs still fail individually) |
| [08](bugs/08-unnamed-instance-var-capture/) | Unnamed `INSTANCE WITH` performs capture-prone substitution (`exit 0` FN) | Unique to `tla-rs` | `src/modules.rs`:795-814 | Unfixed (`v0.24.12` & `main`) |
| [09](bugs/09-assume-extends-ignored/) | `ASSUME FALSE` inside `EXTENDS` modules silently ignored (`exit 0`) | Unique to `tla-rs` | `src/checker.rs`:416-464, `src/modules.rs`:391-424 | Unfixed (`v0.24.12` & `main`) |
| [10](bugs/10-local-defs-and-instances-leak/) | `LOCAL` defs and `LOCAL` named `INSTANCE`s leak across `EXTENDS` (`exit 0`) | Unique to `tla-rs` | `src/parser/spec.rs`:94-106, `src/parser/lexing.rs`:245-260, 336-360 | Unfixed (`v0.24.12` & `main`) |
| [11](bugs/11-disjunctive-fairness-conjunctive/) | `collect_temporal` turns `WF_x(B) \/ WF_x(A)` into conjunction (`exit 0` FN) | Unique to `tla-rs` | `src/ast.rs`:605-680 (lines 631-634) | Unfixed (`v0.24.12` & `main`) |
| [12](bugs/12-nocfg-spec-drops-temporal/) | No-cfg `*Spec --check-liveness` drops negated/implication conjuncts (`exit 0` FN) | Unique to `tla-rs` | `src/parser/spec.rs`:171-175, 459-484, `src/ast.rs`:605-680 | Unfixed (`v0.24.12` & `main`) |
| [13](bugs/13-setmap-in-misparsed-as-setfilter/) | Set map `{(k \in S) : k \in T}` misparsed as `SetFilter` (`exit 0` FN) | Unique to `tla-rs` | `src/parser/primary.rs`:352-394 | Unfixed (`v0.24.12` & `main`) |
| [14](bugs/14-sweep-silent-exit-zero/) | `--sweep` silently exits `0` on invariant, liveness, deadlock, and limit failures | Unique to `tla-rs` | `src/main.rs`:161-176, 246-290 | Unfixed (`v0.24.12` & `main`) |
| [39](bugs/39-parser-paren-disables-jlist-alignment/) | `paren_depth > 0` disables junction-list column alignment, breaking `CASE`/`=>`/`IF`/`\/` (`exit 0` FN & FP) | Unique to `tla-rs` | `src/parser/lexing.rs`:41-44, 160-165, `src/parser/expr.rs`:91-265 | Unfixed (`v0.24.12` & `main`; open issue `#455`) |
| [40](bugs/40-subst-param-let-var-capture/) | `substitution::substitute_expr` captures variables and corrupts `_params` in parameterized `LET G(a)` (`exit 0` FN) | Unique to `tla-rs` | `src/substitution.rs`:633-643, `src/eval/ast_utils.rs`:68-83 | Unfixed (`v0.24.12` & `main`) |
| [46](bugs/46-mod-mul-precedence-soundness/) | `%` parsed at same precedence as `*`/`\div` (`5 % 2 * 2 = 2` instead of `1`; `exit 0` FN & FP) *(FuzzTLA)* | Unique to `tla-rs` | `src/parser/expr.rs`:479-547 | Unfixed (`v0.24.12` & `main`; open `#465`); fixed in local fork `d128684` |

---

## 2. Wrong Evaluation, False Positives, & Trace/Reduction Defects

Bugs where `tla-rs` computes incorrect values, drops `LET`/parameterized fairness, misses symmetric orbit canonicalization, violates call-by-name semantics, reports false positives on valid refinements, or prints invalid counterexample traces.

| ID | Summary | Notes vs TLC | Root Cause (`src/...`) | Upstream / Fork Status (2026-12-13) |
| --- | --- | --- | --- | --- |
| [15](bugs/15-bags-sqsubseteq-zero-and-overflow/) | `Bags` `\sqsubseteq`/`BagIn` zero-count mismatch + unchecked `i64` wrap overflow | Same zero-count as TLC `20`; unique overflow | `src/eval/core.rs`:1417-1613 | Unfixed (`v0.24.12` & `main`) |
| [16](bugs/16-proper-subset-symbolic-equal/) | `ProperSubset` (`\subset`) returns `TRUE` on equal symbolic/structural sets | Unique to `tla-rs` | `src/eval/core.rs`:568-584 | Unfixed (`v0.24.12` & `main`; all 3 invs still fail individually) |
| [17](bugs/17-resolve-spec-drops-param-fairness/) | `resolve_specification` passes un-inlined AST to `collect_temporal`, dropping `WF` | Unique to `tla-rs` | `src/config.rs`:1350-1373 | Unfixed (`v0.24.12` & `main`) |
| [18](bugs/18-qualified-call-by-name-capture/) | `is_operator_reference` treats 0-arg `QualifiedCall` as call-by-name (`TLCSet` & capture) | Unique to `tla-rs` | `src/eval/ast_utils.rs`:230-243, `src/eval/core.rs`:859-864 | Unfixed (`v0.24.12` & `main`); capture half fixed in local fork `f5c66f0` |
| [19](bugs/19-symmetry-trace-violates-next/) | Counterexample trace under `SYMMETRY` prints canonical states violating `Next` | Unique to `tla-rs` | `src/checker.rs`:1217, 1233-1252, 1684 | Unfixed (`v0.24.12` & `main`) |
| [20](bugs/20-operator-precedence-mismatches/) | Operator precedence mismatches (`-2^2 = 4`, `\cup` vs `\X`, `1..2 \cup 3..4` parse err) *(also hit by FuzzTLA via `\` vs `\X` FN)* | Unique to `tla-rs` | `src/parser/expr.rs`:445-625 | **PARTIAL on `main`**: `-2^2` fixed `84dd738` (PR `#466`, **not released**); `\cup/\X` & `..` unfixed (fixed in local fork `dc39693`) |
| [21](bugs/21-refinement-ignores-abs-subscript/) | `--check-refinement` ignores `Abs!Spec`'s `[][Next]_v` subscript | Unique to `tla-rs` | `src/refinement.rs`:80-213 | Unfixed (`v0.24.12` & `main`) |
| [41](bugs/41-symmetry-greedy-canonicalize-blowup/) | `SymmetryConfig::canonicalize` greedy traversal misses symmetric orbits (`4` vs `3`, `314` vs `104` states) | Unique to `tla-rs` | `src/symmetry.rs`:100-172 | Unfixed (`v0.24.12` & `main`) |
| [42](bugs/42-collect-temporal-drops-let-tuple-fairness/) | `collect_temporal` / `resolve_specification` drop `LET`-wrapped and tuple-quantified `WF`/`SF` (`exit 1` FP) | Unique to `tla-rs` | `src/ast.rs`:583-680, `src/config.rs`:1293-1373, `src/checker.rs`:2612-2623 | Unfixed (`v0.24.12` & `main`) |
| [43](bugs/43-eager-let-op-violates-call-by-name/) | Eager evaluation of `LET` defs and op args violates TLA+ call-by-name (`Head of empty sequence`) | Unique to `tla-rs` | `src/eval/core.rs`:866-875, 1663-1670, `src/eval/candidates.rs`:312-326 | **FIXED on `main` (error-deferral)** `0872114` (PR `#307`/`#296`, **not released**; eager `TLCSet` side effects remain); true thunks in local fork `f5c66f0` |
| [48](bugs/48-mod-accepts-nonpositive-divisor/) | `%` accepts non-positive divisors (`(-1) % (-1) = 0`) instead of raising TLC `2169` error *(FuzzTLA)* | Unique to `tla-rs` | `src/eval/core.rs`:658 | **FIXED on `main`** `0498b20` (PR `#283`/`#189`); **not released** (`v0.24.12` repros); fixed in local fork `a0245f9` |
| [49](bugs/49-init-inv-checked-after-next-expansion/) | Safety-only BFS expands `Next` on Init state 0 before checking `Inv` on all Init states *(FuzzTLA)* | Unique to `tla-rs` | `src/checker.rs`:1088-1260 | **FIXED on `main`** `744a10a` (PR `#449`/`#265`); **not released** (`v0.24.12` repros); fixed in local fork `2af8775`+`cc111ef` |

---

## 3. Wrong Rejections, Config/Module Omissions, & Runtime Crashes

Valid TLA+ specifications, `.cfg` overrides, and standard-module invocations rejected or crashed by `tla-rs`, plus unbounded `stacker` OOM panic on cyclic recursion.

| ID | Summary | Notes vs TLC | Root Cause (`src/...`) | Upstream / Fork Status (2026-12-13) |
| --- | --- | --- | --- | --- |
| [22](bugs/22-prime-recursive-let-function/) | Priming recursive `LET` function primes self-calls into `F'`, dropping primed vars | Unique to `tla-rs` | `src/parser/expr.rs`:1094-1099, `src/eval/core.rs`:125-175 | Unfixed (`v0.24.12` & `main`) |
| [23](bugs/23-except-out-of-domain-errors/) | Out-of-domain `EXCEPT` on functions/sequences/records errors instead of no-op | Unique to `tla-rs` | `src/eval/core.rs`:963-994, `src/eval/helpers.rs`:513-576 | Unfixed (`v0.24.12` & `main`); fixed in local fork `c4736b0` |
| [24](bugs/24-qualified-call-temporal-init-crash/) | `QualifiedCall` (`I!Prop`, `I!Fair`) ignored by temporal extraction (`Init` crash) | Unique to `tla-rs` | `src/ast.rs`:605-729, 942-949 | Unfixed (`v0.24.12` & `main`) |
| [25](bugs/25-qualified-call-higher-order-arg/) | `QualifiedCall` omits higher-order operator check (`M!Apply(Inc, 5)`) | Unique to `tla-rs` | `src/eval/core.rs`:1789-1806, 1861-1870 | Unfixed (`v0.24.12` & `main`); fixed in local fork `f5c66f0` |
| [26](bugs/26-param-instance-nested-instance/) | Parameterized `INSTANCE` fails to resolve nested named `INSTANCE` | Unique to `tla-rs` | `src/checker.rs`:671-684, `src/modules.rs`:891-1008 | Unfixed (`v0.24.12` & `main`) |
| [27](bugs/27-cfg-constant-subst-builtin-set/) | Config `CONSTANT Name <- BuiltinSet` (`Nat`/`BOOLEAN`) rejected | Unique to `tla-rs` | `src/config.rs`:949-964, `src/checker.rs`:524-546 | Unfixed (`v0.24.12` & `main`) |
| [28](bugs/28-stdlib-named-op-requires-lambda/) | `SelectSeq` and `BagOfAll` reject named 1-arg operators, requiring literal `LAMBDA` | Unique to `tla-rs` | `src/eval/core.rs`:1191-1217, 1566-1604 | **PARTIAL on `main`**: `SelectSeq` fixed `b4439de` (PR `#388`/`#212`, **not released**); `BagOfAll` still unfixed |
| [29](bugs/29-cyclic-recursive-fcn-oom-panic/) | Cyclic recursive function triggers unbounded `stacker` mmap growth / OOM panic | Unique to `tla-rs` | `src/eval/recursive.rs`:235-281, `src/eval/core.rs`:27-32 | Unfixed (`v0.24.12` & `main`) |
| [30](bugs/30-cfg-specification-named-instance/) | `SPECIFICATION` fails when referencing named `INSTANCE` definition `M!SpecDirect` | Unique to `tla-rs` | `src/config.rs`:1329-1391, `src/main.rs`:944 | Unfixed (`v0.24.12` & `main`) |
| [31](bugs/31-implies-in-init-next-enabled/) | Action/`Init`/`ENABLED` evaluator fails on `=>` containing variable bindings | Unique to `tla-rs` | `src/eval/walk.rs`:346-468, `src/eval/init.rs`:89-143 | **PARTIAL on `main` (3/4)**: walk/Init/ENABLED fixed `3d9db21` (PR `#453`/`#290`, **not released**); `inference` still fails (`#464`) |
| [32](bugs/32-prime-nonrec-param-let/) | Prime distribution/substitution corrupts non-recursive parameterized `LET F(a) == ...` | Unique to `tla-rs` | `src/parser/expr.rs`:1094-1147, `src/substitution.rs`:167, 234 | Unfixed (`v0.24.12` & `main`) |
| [33](bugs/33-parse-subscript-qualified-ident/) | `parse_subscript` rejects qualified subscripts `I!w` in `[][A]_I!w` and `WF_I!w(A)` | Unique to `tla-rs` | `src/parser/primary.rs`:653-658 | Unfixed (`v0.24.12` & `main`) |
| [34](bugs/34-parse-unchanged-nested-parens/) | `parse_unchanged` rejects nested tuple `UNCHANGED << <<x>>, y >>` and `(<<x, y>>)` | Unique to `tla-rs` | `src/parser/primary.rs`:702-763 | **PARTIAL — RELEASED in `v0.24.12`**: `(<<x, y>>)` fixed `2677793` (PR `#426`/`#250`); nested `<< <<x>>, y >>` unfixed (`#357`); both fixed in local fork `0439c68` |
| [35](bugs/35-cfg-override-op-builtin/) | Config operator override `CONSTANT Op <- BuiltinOp` (`Len`) rejected | Unique to `tla-rs` | `src/config.rs`:799-839 | Unfixed (`v0.24.12` & `main`) |
| [36](bugs/36-cfg-constant-higher-order-override/) | `CONSTANT Op(_, _)` higher-order operator override in `.cfg` rejected | Unique to `tla-rs` | `src/parser/spec.rs`:535-551, `src/config.rs`:785-789 | Unfixed (`v0.24.12` & `main`) |
| [37](bugs/37-wf-sf-diamond-action-crash/) | `WF_v(<<A>>_v)` and `SF_v(<<A>>_v)` crash fairness evaluation | Unique to `tla-rs` | `src/liveness.rs`:164-242, `src/eval/core.rs`:1734-1736 | **FIXED on `main`** `74717cf` (PR `#452`/`#188`); **not released** (`v0.24.12` repros) |
| [38](bugs/38-enabled-in-init-undefined-var/) | `ENABLED Act` in `Init` fails with undefined variable even when `Act` reads no unprimed vars | Unique to `tla-rs` | `src/eval/core.rs`:1738-1761 | Unfixed (`v0.24.12` & `main`); fixed in local fork `0ab8f42` |
| [44](bugs/44-string-intersect-setminus-enumerates/) | Finite set `\cap` and `\` with `STRING` attempt to enumerate `STRING` in default mode | Unique to `tla-rs` | `src/stdlib.rs`:11, `src/eval/core.rs`:518-528 | Unfixed (`v0.24.12` & `main`) |
| [45](bugs/45-symbolic-seq-member-fncall-if/) | Symbolic `Seq(S)` `\in` membership fails when `Seq(S)` comes from `FnCall` or `IF-THEN-ELSE` | Unique to `tla-rs` | `src/eval/helpers.rs`:117-130, 208-296, `src/eval/core.rs`:279-282 | Unfixed (`v0.24.12` & `main`) |
| [47](bugs/47-lazy-fcn-literal-in-record-field/) | Eager function-literal eval in unused record field `[a \|-> [k \in {1} \|-> ...], b \|-> FALSE]["b"]` crashes *(FuzzTLA)* | Unique to `tla-rs` | `src/eval/core.rs` | Unfixed (`v0.24.12` & `main`); fixed in local fork `7410268` |
| [50](bugs/50-ltl-tableau-nested-box-explosion/) | LTL tableau construction explodes past `4096` nodes on nested `[][]` modalities *(FuzzTLA)* | Unique to `tla-rs` | `src/ltl.rs`, `src/tableau.rs` | Unfixed (`v0.24.12` & `main`); fixed in local fork `b070151` |
| [51](bugs/51-init-disjunction-no-short-circuit/) | `Init` fails to short-circuit `TRUE \/ <error>` after all state variables are bound *(FuzzTLA)* | Unique to `tla-rs` | `src/eval/walk.rs`:345-530 | **FIXED on `main`** `0831f41` (PR `#339`/`#345`); **not released** (`v0.24.12` & local fork `b070151` repro) |

---

## 4. Additional Local Fuzzing Fork Fixes & Fork-Only Regressions (Not Part of `01`–`51`)

### Additional Compatibility Fixes Checked Against Upstream (2026-12-13)
| Local Fuzzing Fork Commit (`main..b070151`) | `v0.24.12` (released) | `main @ c58cb4fb` (UNRELEASED) | Upstream Tracking |
| --- | --- | --- | --- |
| `0439c68` paren `UNCHANGED` & `[]([Next]_v)` | **FIXED** (`v0.24.12`) | **FIXED** | Released in `v0.24.12` (`2677793`, PR `#426` / `#250`; see Bug `34`) |
| `4f07a09` TLA+ labels + parameterized labels | Unfixed | **MOSTLY FIXED** (`UNCHANGED (lbl :: <<v>>)` still fails) | `cca6665` (PR `#431`, `2026-12-10`, **not released**; `#420`/`#422`) |
| `9ce9244` higher-order op params in `LET` | Unfixed | Unfixed | Open issue `#423` |
| `f5c66f0` lazy `LET` & op args | Unfixed | **PARTIAL** (error deferral only; eager `TLCSet` remains) | `0872114` (PR `#307` / `#296`, **not released**; see Bug `43`) |
| `c4736b0` out-of-domain `EXCEPT` no-op | Unfixed | Unfixed | Same as Bug `23` |
| `a1df9e2` empty `Init` -> `PASS (0 states)` | Unfixed | Unfixed | Open issue `#424` |
| `4b82622` `0^0` undefined domain error | Unfixed (`0^0 = 1`) | Unfixed (`0^0 = 1`) | Unfixed upstream |
| `7b602be` BigInt literal `> i64` in dead branch | Unfixed | Unfixed | Unfixed upstream |
| `2b0335f` primed state-independent expr in `in_next_state` | Unfixed | Unfixed | Unfixed upstream |
| `5407f77` lazy LTL atom eval on vacuous `~>` | Unfixed | Unfixed | Unfixed upstream |
| `69eb1de` symbolic infinite `Nat`/`Int` by default | Unfixed | Unfixed (`8f00ed5` PR `#467` only warns) | Bounded `0..100`/`-100..100` remains default (`#226` / `#467`) |
| `0ab8f42` `ENABLED` const action in `Init` | Unfixed | Unfixed | Same as Bug `38` |
| `df19c26` `Any` as user-defined identifier | Unfixed | Unfixed | Unfixed upstream |
| `f6b5a11` `--module-path` / `TLA_LIBRARY` | Absent | Absent | Not implemented upstream |

### Fork-Only Regressions Excluded From Upstream Suite `01`–`51` (Fixed Cleanly in History)
Empirical verification against `v0.24.12` and `main @ c58cb4fb` confirmed that 4 bugs surfaced during fuzzing of our local fork were regressions introduced by earlier drafts of our local lazy/partial-eval patches—**not** upstream `fabracht/tla-rs` bugs. All 4 were root-caused and folded directly into their introducing commits on the cleaned 23-commit branch (`main..b070151`, verified regression-free across all `23/23` commits):
1. **Operator param lost in function literal with binder arg (`Bug4ParamInFuncWithBinderArg`)** — passes on `v0.24.12` and `main` (3ms); fixed directly inside `f5c66f0` (lazy `LET` / op args).
2. **`O(2^N)` recursive fn returning record with `LET` (`Bug7RecFunLetNoMemo`)** — passes on `v0.24.12` and `main` (4ms even at `n = 30`); fixed directly inside `7410268` (lazy function literals in records/tuples/projections).
3. **Infinite loop on nested `Op(...Op(x)...)` with higher-order `LET Ap(G(_), v)` + `Pair` (`Bug10_v4`/`v7`)** — hits upstream parse error `#423` on `v0.24.12` and `main` (non-HO and top-level `Ap` variants pass in 2–5ms); caused by unconditional `contains_prime_ref` substitution and fixed directly inside `f5c66f0` + `7410268`.
4. **Priming local wrapper delegating to `INSTANCE` op `MyOp(x)'` (`Bug11e_SelfContainedInstance`)** — passes on `v0.24.12` and `main` (2 states, 3ms); shared root cause with #3 and fixed directly inside `f5c66f0`.
