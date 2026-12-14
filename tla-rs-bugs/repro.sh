#!/usr/bin/env bash
set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TLA="${TLA:-tla}"

VERBOSE=0
FILTERS=()
for arg in "$@"; do
  case "$arg" in
    -v|--verbose) VERBOSE=1 ;;
    -h|--help)
      cat <<'EOF'
Usage: ./repro.sh [-v|--verbose] [filter...]

Runs tla-rs bug reproductions in isolated temporary working directories.
Requires `tla` (tla-rs) on $PATH (override via TLA=/path/to/tla).

Examples:
  ./repro.sh              # Run all 51 bugs
  ./repro.sh 01           # Run bug 01
  ./repro.sh 05 07 14     # Run bugs 05, 07, and 14
  ./repro.sh -v sweep     # Run matching bugs verbosely
EOF
      exit 0
      ;;
    *) FILTERS+=("$arg") ;;
  esac
done

if ! command -v "$TLA" >/dev/null 2>&1; then
  echo "ERROR: '$TLA' not found on PATH. Set TLA=/path/to/tla or add it to PATH." >&2
  exit 2
fi

TMP_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/tla-rs-bugs-repro.XXXXXX")"
trap 'rm -rf "$TMP_ROOT"' EXIT

PASS_COUNT=0
FAIL_COUNT=0
SKIP_COUNT=0

matches_filter() {
  local id="$1"
  if [ "${#FILTERS[@]}" -eq 0 ]; then
    return 0
  fi
  local f
  for f in "${FILTERS[@]}"; do
    if [[ "$id" == *"$f"* ]]; then
      return 0
    fi
  done
  return 1
}

run_tla_case() {
  local label="$1"
  local bug_dir="$2"
  local expected_rc="$3"
  local expected_grep="$4"
  local extra_env="$5"
  shift 5

  local work="$TMP_ROOT/work_${PASS_COUNT}_${FAIL_COUNT}_$RANDOM"
  mkdir -p "$work"
  cp "$REPO_DIR/bugs/$bug_dir"/*.tla "$work/" 2>/dev/null || true
  cp "$REPO_DIR/bugs/$bug_dir"/*.cfg "$work/" 2>/dev/null || true

  local out rc=0
  if [ -n "$extra_env" ]; then
    out="$(cd "$work" && env "$extra_env" "$TLA" "$@" 2>&1)" || rc=$?
  else
    out="$(cd "$work" && "$TLA" "$@" 2>&1)" || rc=$?
  fi

  local ok=1
  if [ "$rc" -ne "$expected_rc" ]; then
    ok=0
  fi
  if [ -n "$expected_grep" ] && ! printf '%s\n' "$out" | grep -Eq "$expected_grep"; then
    ok=0
  fi

  if [ "$ok" -eq 1 ]; then
    printf '  [REPRODUCED] %-40s (exit=%d, expected=%d)\n' "$label" "$rc" "$expected_rc"
    PASS_COUNT=$((PASS_COUNT + 1))
  else
    printf '  [FAILED]     %-40s (exit=%d, expected=%d, pattern=%s)\n' "$label" "$rc" "$expected_rc" "$expected_grep"
    printf '%s\n' "$out" | sed 's/^/      | /'
    FAIL_COUNT=$((FAIL_COUNT + 1))
  fi
  if [ "$VERBOSE" -eq 1 ] && [ "$ok" -eq 1 ]; then
    printf '%s\n' "$out" | tail -n 12 | sed 's/^/      | /'
  fi
}

run_bug_01() {
  local d="01-tuple-binder-arity-type"
  echo "=== 01: Tuple binder destructuring omits arity & type checks ==="
  run_tla_case "TupleArityMin (all 6 pass silently)" "$d" 0 "Model checking complete\. No errors found" "" TupleArityMin.tla --config TupleArityMin.cfg
}

run_bug_02() {
  local d="02-double-prime-accepted"
  echo "=== 02: Double priming accepted & UNCHANGED x' collapsed ==="
  run_tla_case "DoublePrimeMin (accepts (x')' & Unch(x'))" "$d" 1 "Invariant 0 \(Inv\) violated" "" DoublePrimeMin.tla --config DoublePrimeMin.cfg
}

run_bug_03() {
  local d="03-sortseq-swallows-comparator-error"
  echo "=== 03: SortSeq silently swallows comparator EvalError ==="
  run_tla_case "SortSeqErrMin (swallows div-by-zero)" "$d" 0 "Model checking complete\. No errors found" "" SortSeqErrMin.tla --config SortSeqErrMin.cfg
}

run_bug_04() {
  local d="04-let-dynamic-var-capture"
  echo "=== 04: LET operator definitions capture caller parameters ==="
  run_tla_case "LexCaptureMin (FN: exits 0 on violation)" "$d" 0 "Model checking complete\. No errors found" "" LexCaptureMin.tla --config LexCaptureMin.cfg
}

run_bug_05() {
  local d="05-prime-expr-bound-var-capture"
  echo "=== 05: prime_expr primes bound variables across SetFilter/quantifiers ==="
  run_tla_case "OuterP (FN: k' capture exits 0)" "$d" 0 "Model checking complete\. No errors found" "" OuterP.tla --config OuterP.cfg
  run_tla_case "PrimeBoundCapture (FN: \\E x capture exits 0)" "$d" 0 "Model checking complete\. No errors found" "" PrimeBoundCapture.tla --config PrimeBoundCapture.cfg
}

run_bug_06() {
  local d="06-partial-prime-mutates-unprimed"
  echo "=== 06: walk/inference preserve unprimed indices on f'[1] = 99 ==="
  run_tla_case "PartialPrimeMin walk (FN: exits 0)" "$d" 0 "Model checking complete\. No errors found" "" PartialPrimeMin.tla --config PartialPrimeMin.cfg
  run_tla_case "PartialPrimeMin inference (FN: exits 0)" "$d" 0 "Model checking complete\. No errors found" "TLA_ENGINE=inference" PartialPrimeMin.tla --config PartialPrimeMin.cfg
}

run_bug_07() {
  local d="07-cardinality-subset-signed-bound"
  echo "=== 07: Cardinality optimization on SUBSET negative/saturating bounds ==="
  run_tla_case "CombCardBug (FN: exits 0 on violated Inv)" "$d" 0 "Model checking complete\. No errors found" "" CombCardBug.tla --config CombCardBug.cfg
  run_tla_case "CardNeg32Min (all 4 invariants violate)" "$d" 1 "4 violation\(s\) found" "" CardNeg32Min.tla --config CardNeg32Min.cfg --continue
}

run_bug_08() {
  local d="08-unnamed-instance-var-capture"
  echo "=== 08: Unnamed INSTANCE WITH captures operator parameters ==="
  run_tla_case "UnnamedInstCapture (FN: exits 0)" "$d" 0 "Model checking complete\. No errors found" "" UnnamedInstCapture.tla --config UnnamedInstCapture.cfg
}

run_bug_09() {
  local d="09-assume-extends-ignored"
  echo "=== 09: ASSUME FALSE in EXTENDS module silently ignored ==="
  run_tla_case "AssumeExtendsMin (FN: ignores ASSUME FALSE)" "$d" 0 "Model checking complete\. No errors found" "" AssumeExtendsMin.tla --config AssumeExtendsMin.cfg
}

run_bug_10() {
  local d="10-local-defs-and-instances-leak"
  echo "=== 10: LOCAL defs & LOCAL named INSTANCEs leak across EXTENDS ==="
  run_tla_case "LocalLeakMin (leaks LOCAL Secret)" "$d" 0 "Model checking complete\. No errors found" "" LocalLeakMin.tla --config LocalLeakMin.cfg
  run_tla_case "Mod_LocalInstLeak (leaks LOCAL M!Val)" "$d" 0 "Model checking complete\. No errors found" "" Mod_LocalInstLeak.tla --config Mod_LocalInstLeak.cfg
}

run_bug_11() {
  local d="11-disjunctive-fairness-conjunctive"
  echo "=== 11: collect_temporal makes disjunctive fairness conjunctive ==="
  run_tla_case "DisjFairMin tableau (FN: exits 0)" "$d" 0 "Model checking complete\. No errors found" "" DisjFairMin.tla --config DisjFairMin.cfg --check-liveness --liveness-engine tableau
  run_tla_case "DisjFairMin legacy (FN: exits 0)" "$d" 0 "Model checking complete\. No errors found" "" DisjFairMin.tla --config DisjFairMin.cfg --check-liveness --liveness-engine legacy
}

run_bug_12() {
  local d="12-nocfg-spec-drops-temporal"
  echo "=== 12: No-cfg *Spec drops negated/implication temporal conjuncts ==="
  run_tla_case "NoCfgTemporalDropMin (FN: drops ~<>)" "$d" 0 "Model checking complete\. No errors found" "" NoCfgTemporalDropMin.tla --check-liveness
  run_tla_case "ImpSpec (FN: drops => <>)" "$d" 0 "Model checking complete\. No errors found" "" ImpSpec.tla --check-liveness
  run_tla_case "PositiveSpec (baseline direct <> fails)" "$d" 1 "Liveness property violated" "" PositiveSpec.tla --check-liveness
}

run_bug_13() {
  local d="13-setmap-in-misparsed-as-setfilter"
  echo "=== 13: Set map {(k \\in S) : k \\in T} misparsed as SetFilter ==="
  run_tla_case "SetMapInMin FN (exits 0 on wrong set)" "$d" 0 "Model checking complete\. No errors found" "" SetMapInMin.tla --config SetMapInMin_FN.cfg
  run_tla_case "SetMapInMin Ok (violates valid inv)" "$d" 1 "Invariant 0 \(Inv_Ok\) violated" "" SetMapInMin.tla --config SetMapInMin_Ok.cfg
}

run_bug_14() {
  local d="14-sweep-silent-exit-zero"
  echo "=== 14: --sweep silently exits 0 on invariant & liveness failures ==="
  run_tla_case "SweepBugMin single (baseline: exits 1)" "$d" 1 "Invariant 0 \(Inv\) violated" "" SweepBugMin.tla --config SweepBugMin.cfg -c N=3
  run_tla_case "SweepBugMin --sweep (silent exit 0)" "$d" 0 "0\.000s" "" SweepBugMin.tla --config SweepBugMin.cfg --sweep "N=1;2;3"
  run_tla_case "SweepDeadlockMin single (baseline: 1)" "$d" 1 "Liveness property violated" "" SweepDeadlockMin.tla --config SweepDeadlockMin.cfg --check-liveness -c N=1
  run_tla_case "SweepDeadlockMin --sweep (silent exit 0)" "$d" 0 "0\.000s" "" SweepDeadlockMin.tla --config SweepDeadlockMin.cfg --check-liveness --sweep "N=1;2"
}

run_bug_15() {
  local d="15-bags-sqsubseteq-zero-and-overflow"
  echo "=== 15: Bags \\sqsubseteq/BagIn zero-count & unchecked i64 wrap ==="
  run_tla_case "BagsSqSubMin InvZero (violates)" "$d" 1 "Invariant 0 \(InvZero\) violated" "" BagsSqSubMin.tla --config BagsSqSubMin.cfg
  run_tla_case "BagsSqSubMin InvBagIn (violates)" "$d" 1 "Invariant 0 \(InvBagIn\) violated" "" BagsSqSubMin.tla --config InvBagInOnly.cfg
  run_tla_case "BagsAddOverflow (wraps to MIN_INT)" "$d" 1 "x = -9223372036854775808" "" BagsAddOverflow.tla --config BagsAddOverflow.cfg
}

run_bug_16() {
  local d="16-proper-subset-symbolic-equal"
  echo "=== 16: ProperSubset (\\subset) TRUE on equal symbolic sets ==="
  run_tla_case "ProperSubsetMin (InvPow/Rec/Fn violate)" "$d" 1 "3 violation\(s\) found" "" ProperSubsetMin.tla --config ProperSubsetMin.cfg --continue
}

run_bug_17() {
  local d="17-resolve-spec-drops-param-fairness"
  echo "=== 17: resolve_specification drops fairness in parameterized ops ==="
  run_tla_case "FairParamDropMin (bogus liveness fail)" "$d" 1 "Liveness property violated: Prop" "" FairParamDropMin.tla --config FairParamDropMin.cfg --check-liveness
}

run_bug_18() {
  local d="18-qualified-call-by-name-capture"
  echo "=== 18: 0-arg QualifiedCall treated as call-by-name ==="
  run_tla_case "QualCallByNameMin (double-evals TLCSet)" "$d" 1 "x = 3" "" QualCallByNameMin.tla --config QualCallByNameMin.cfg
  run_tla_case "QualCaptureTest (captures LET y == 99)" "$d" 1 "x = 99" "" QualCaptureTest.tla --config QualCaptureTest.cfg
}

run_bug_19() {
  local d="19-symmetry-trace-violates-next"
  echo "=== 19: SYMMETRY trace prints canonical states violating Next ==="
  run_tla_case "SymTraceMin (m1,m2 -> m1,m2 violates Next)" "$d" 1 "Invariant 0 \(Inv\) violated" "" SymTraceMin.tla --config SymTraceMin.cfg --allow-deadlock
}

run_bug_20() {
  local d="20-operator-precedence-mismatches"
  echo "=== 20: Operator precedence mismatches (-2^2, \\cup/\\X, ..) ==="
  run_tla_case "PrecEvalMin (-2^2 & \\cup/\\X violate)" "$d" 1 "2 violation\(s\) found" "" PrecEvalMin.tla --config PrecEvalMin.cfg --continue
  run_tla_case "PrecRangeCupMin (1..2 \\cup 3..4 parse err)" "$d" 1 "unexpected (\`|')\.\." "" PrecRangeCupMin.tla --config PrecRangeCupMin.cfg
}

run_bug_21() {
  local d="21-refinement-ignores-abs-subscript"
  echo "=== 21: --check-refinement ignores Abs!Spec subscript ==="
  run_tla_case "ConcSub (rejects valid stutter on y)" "$d" 1 "Refinement violated" "" ConcSub.tla --config ConcSub.cfg --check-refinement A
}

run_bug_22() {
  local d="22-prime-recursive-let-function"
  echo "=== 22: Priming recursive LET fn primes self-call F' ==="
  run_tla_case "PrimeLetRecMin (undefined variable x')" "$d" 1 "undefined variable (\`|')x'" "" PrimeLetRecMin.tla --config PrimeLetRecMin.cfg
}

run_bug_23() {
  local d="23-except-out-of-domain-errors"
  echo "=== 23: Out-of-domain EXCEPT raises runtime error ==="
  run_tla_case "ExceptOOD (errors on missing key 2)" "$d" 1 "not in function domain" "" ExceptOOD.tla --config ExceptOOD.cfg
}

run_bug_24() {
  local d="24-qualified-call-temporal-init-crash"
  echo "=== 24: QualifiedCall ignored by temporal extraction ==="
  run_tla_case "QualPropOnly (I!Live fails in Init)" "$d" 1 "temporal operator <> .* reached eval" "" QualPropOnly.tla --config QualPropOnly.cfg --check-liveness
  run_tla_case "QualFairOnly (I!Fair fails in Init)" "$d" 1 "temporal operator WF_vars .* reached eval" "" QualFairOnly.tla --config QualFairOnly.cfg --check-liveness
}

run_bug_25() {
  local d="25-qualified-call-higher-order-arg"
  echo "=== 25: QualifiedCall omits higher-order operator check ==="
  run_tla_case "QualHOMin (M!Apply(Inc, 5) undefined)" "$d" 1 "undefined variable \`Inc\`|undefined variable 'Inc'" "" QualHOMin.tla --config QualHOMin.cfg
}

run_bug_26() {
  local d="26-param-instance-nested-instance"
  echo "=== 26: Parameterized INSTANCE skips nested INSTANCE ==="
  run_tla_case "ParamInstNestedMin (instance J not found)" "$d" 1 "instance J not found" "" ParamInstNestedMin.tla --config ParamInstNestedMin.cfg
}

run_bug_27() {
  local d="27-cfg-constant-subst-builtin-set"
  echo "=== 27: Config CONSTANT Name <- BuiltinSet rejected ==="
  run_tla_case "ConstSubBuiltinMin (no definition 'Nat')" "$d" 1 "no definition 'Nat'" "" ConstSubBuiltinMin.tla --config ConstSubBuiltinMin.cfg
}

run_bug_28() {
  local d="28-stdlib-named-op-requires-lambda"
  echo "=== 28: SelectSeq & BagOfAll reject named 1-arg operators ==="
  run_tla_case "NamedOpStdlibMin (SelectSeq requires LAMBDA)" "$d" 1 "SelectSeq test must be a LAMBDA" "" NamedOpStdlibMin.tla --config NamedOpStdlibMin.cfg
  run_tla_case "BagOfAllNamed (BagOfAll requires LAMBDA)" "$d" 1 "BagOfAll requires a LAMBDA" "" BagOfAllNamed.tla --config BagOfAllNamed.cfg
}

run_bug_29() {
  local d="29-cyclic-recursive-fcn-oom-panic"
  echo "=== 29: Cyclic recursive function triggers stacker OOM panic ==="
  local work="$TMP_ROOT/work_rec_cyclic"
  mkdir -p "$work"
  cp "$REPO_DIR/bugs/$d"/*.tla "$REPO_DIR/bugs/$d"/*.cfg "$work/"
  local out rc=0
  out="$(cd "$work" && (ulimit -v 1048576 2>/dev/null || true; timeout 3 "$TLA" RecCyclicMin.tla --config RecCyclicMin.cfg) 2>&1)" || rc=$?
  if [ "$rc" -eq 134 ] && printf '%s\n' "$out" | grep -Eq "mmap failed to allocate stack|Cannot allocate memory"; then
    printf '  [REPRODUCED] %-40s (exit=%d, expected=%d)\n' "RecCyclicMin (bounded ulimit OOM panic)" "$rc" 134
    PASS_COUNT=$((PASS_COUNT + 1))
  else
    printf '  [FAILED]     %-40s (exit=%d, expected=%d)\n' "RecCyclicMin (bounded ulimit OOM panic)" "$rc" 134
    printf '%s\n' "$out" | sed 's/^/      | /'
    FAIL_COUNT=$((FAIL_COUNT + 1))
  fi
}

run_bug_30() {
  local d="30-cfg-specification-named-instance"
  echo "=== 30: SPECIFICATION fails on named INSTANCE M!SpecDirect ==="
  run_tla_case "NamedInstSpecMin (expected Init /\\ [][Next])" "$d" 1 "expected Init /\\\\ \[\]\[Next\]_vars" "" NamedInstSpecMin.tla --config NamedInstSpecMin.cfg --check-liveness
}

run_bug_31() {
  local d="31-implies-in-init-next-enabled"
  echo "=== 31: Action/Init/ENABLED fails on => with variable bindings ==="
  run_tla_case "ImpActionMin walk (undefined x')" "$d" 1 "undefined variable" "" ImpActionMin.tla --config ImpActionMin.cfg
  run_tla_case "ImpInitMin walk (undefined x)" "$d" 1 "undefined variable" "" ImpInitMin.tla --config ImpInitMin.cfg
  run_tla_case "ImpInitMin inference (0 initial states)" "$d" 1 "no initial states found" "TLA_ENGINE=inference" ImpInitMin.tla --config ImpInitMin.cfg
  run_tla_case "ImpliesTest_En (ENABLED => fails)" "$d" 1 "undefined variable" "" ImpliesTest.tla --config ImpliesTest_En.cfg
}

run_bug_32() {
  local d="32-prime-nonrec-param-let"
  echo "=== 32: Priming corrupts non-recursive parameterized LET F(a) ==="
  run_tla_case "ParamLetPrimeMin (undefined variable F)" "$d" 1 "undefined variable" "" ParamLetPrimeMin.tla --config ParamLetPrimeMin.cfg
  run_tla_case "MainInstLetParamMin2 (INSTANCE WITH)" "$d" 1 "undefined variable" "" MainInstLetParamMin2.tla --config MainInstLetParamMin2.cfg
}

run_bug_33() {
  local d="33-parse-subscript-qualified-ident"
  echo "=== 33: parse_subscript rejects qualified subscripts I!w ==="
  run_tla_case "SubscriptQualMin ([][Act]_I!w)" "$d" 1 "unexpected \`!\`|unexpected '!'" "" SubscriptQualMin.tla --config SubscriptQualMin.cfg --check-liveness
  run_tla_case "WFQualMin (WF_I!w(Act))" "$d" 1 "unexpected \`!\`|unexpected '!'" "" WFQualMin.tla --config WFQualMin.cfg --check-liveness
}

run_bug_34() {
  local d="34-parse-unchanged-nested-parens"
  echo "=== 34: parse_unchanged rejects nested tuple & parenthesized UNCHANGED ==="
  run_tla_case "UnchExprMin (nested tuple << <<x>>, y >>)" "$d" 1 "expected identifier" "" UnchExprMin.tla --config UnchExprMin.cfg
  run_tla_case "UnchParensMin (parenthesized (<<x, y>>))" "$d" 1 "expected identifier" "" UnchParensMin.tla --config UnchParensMin.cfg
}

run_bug_35() {
  local d="35-cfg-override-op-builtin"
  echo "=== 35: Config CONSTANT Op <- BuiltinOp (Len) rejected ==="
  run_tla_case "OverrideBuiltinMin (no definition 'Len')" "$d" 1 "no definition 'Len'" "" OverrideBuiltinMin.tla --config OverrideBuiltinMin.cfg
}

run_bug_36() {
  local d="36-cfg-constant-higher-order-override"
  echo "=== 36: CONSTANT Op(_, _) higher-order override rejected ==="
  run_tla_case "ConstOpOverrideMin ('MyComb' takes params)" "$d" 1 "takes parameters" "" ConstOpOverrideMin.tla --config ConstOpOverrideMin.cfg
}

run_bug_37() {
  local d="37-wf-sf-diamond-action-crash"
  echo "=== 37: WF_v(<<A>>_v) and SF_v(<<A>>_v) crash fairness eval ==="
  run_tla_case "WFAngleMin (diamond action reached eval)" "$d" 1 "diamond action.*reached eval" "" WFAngleMin.tla --config WFAngleMin.cfg --check-liveness
  run_tla_case "SFAngleMin (diamond action reached eval)" "$d" 1 "diamond action.*reached eval" "" SFAngleMin.tla --config SFAngleMin.cfg --check-liveness
}

run_bug_38() {
  local d="38-enabled-in-init-undefined-var"
  echo "=== 38: ENABLED Act in Init fails with undefined variable ==="
  run_tla_case "EnabledInitMin (undefined variable x)" "$d" 1 "undefined variable" "" EnabledInitMin.tla --config EnabledInitMin.cfg
}

run_bug_39() {
  local d="39-parser-paren-disables-jlist-alignment"
  echo "=== 39: paren_depth > 0 disables junction-list column alignment ==="
  run_tla_case "ParenCaseFN (FN: exits 0 on violation)" "$d" 0 "Model checking complete\. No errors found" "" ParenCaseFN.tla --config ParenCaseFN.cfg --allow-deadlock
  run_tla_case "ParenImpliesFN (FN: exits 0)" "$d" 0 "Model checking complete\. No errors found" "" ParenImpliesFN.tla --config ParenImpliesFN.cfg --allow-deadlock
  run_tla_case "ParenIfFN (FN: exits 0)" "$d" 0 "Model checking complete\. No errors found" "" ParenIfFN.tla --config ParenIfFN.cfg --allow-deadlock
  run_tla_case "ParenOrFN (FN: exits 0)" "$d" 0 "Model checking complete\. No errors found" "" ParenOrFN.tla --config ParenOrFN.cfg --allow-deadlock
  run_tla_case "ParenCaseNextFP (bogus transition y=1)" "$d" 1 "Invariant 0 \(Inv\) violated" "" ParenCaseNextFP.tla --config ParenCaseNextFP.cfg --allow-deadlock
  run_tla_case "ParenCaseAssignErr (unassigned z)" "$d" 1 "variable\(s\) not assigned in action Next: z" "" ParenCaseAssignErr.tla --config ParenCaseAssignErr.cfg --allow-deadlock
}

run_bug_40() {
  local d="40-subst-param-let-var-capture"
  echo "=== 40: substitute_expr captures & corrupts _params in LET G(a) ==="
  run_tla_case "InstParamLetFN (FN: exits 0)" "$d" 0 "Model checking complete\. No errors found" "" InstParamLetFN.tla --config InstParamLetFN.cfg
  run_tla_case "DirectHOParamLetFN (FN: exits 0)" "$d" 0 "Model checking complete\. No errors found" "" DirectHOParamLetFN.tla --config DirectHOParamLetFN.cfg
}

run_bug_41() {
  local d="41-symmetry-greedy-canonicalize-blowup"
  echo "=== 41: SymmetryConfig::canonicalize greedy traversal misses orbits ==="
  run_tla_case "SymCanonicalMin (4 states vs TLC 3)" "$d" 0 "Reachable states: 4" "" SymCanonicalMin.tla --config SymCanonicalMin.cfg
  run_tla_case "SymCanonical3Min (314 states vs 104)" "$d" 0 "Reachable states: 314" "" SymCanonical3Min.tla --config SymCanonical3Min.cfg
}

run_bug_42() {
  local d="42-collect-temporal-drops-let-tuple-fairness"
  echo "=== 42: collect_temporal drops LET-wrapped & tuple-quantified WF ==="
  run_tla_case "SpecLetWF (drops LET WF, bogus exit 1)" "$d" 1 "Liveness property violated: Prop" "" SpecLetWF.tla --config SpecLetWF.cfg --check-liveness
  run_tla_case "QuantTupleWF (drops tuple \\A WF)" "$d" 1 "Liveness property violated: Prop" "" QuantTupleWF.tla --config QuantTupleWF.cfg --check-liveness
}

run_bug_43() {
  local d="43-eager-let-op-violates-call-by-name"
  echo "=== 43: Eager LET and op args violate TLA+ call-by-name semantics ==="
  run_tla_case "LazyLetOpMin (Head of empty sequence)" "$d" 1 "Head of empty sequence" "" LazyLetOpMin.tla --config LazyLetOpMin.cfg
  run_tla_case "LazyLetOpMin_LetOnly (eager LET crash)" "$d" 1 "Head of empty sequence" "" LazyLetOpMin.tla --config LazyLetOpMin_LetOnly.cfg
  run_tla_case "LazyLetOpMin_OpOnly (eager op arg)" "$d" 1 "Head of empty sequence" "" LazyLetOpMin.tla --config LazyLetOpMin_OpOnly.cfg
}

run_bug_44() {
  local d="44-string-intersect-setminus-enumerates"
  echo "=== 44: Finite \\cap and \\ with STRING enumerate STRING ==="
  run_tla_case "StringSetOpsMin (enumerates STRING)" "$d" 1 "cannot enumerate the infinite set STRING" "" StringSetOpsMin.tla --config StringSetOpsMin.cfg
}

run_bug_45() {
  local d="45-symbolic-seq-member-fncall-if"
  echo "=== 45: Symbolic Seq(S) \\in fails when returned by FnCall or IF ==="
  run_tla_case "SymSetFnCall (SeqOf(S) cannot enumerate)" "$d" 1 "Seq\(S\) cannot be enumerated" "" SymSetFnCall.tla --config SymSetMin.cfg
  run_tla_case "SymSetIf (IF..Seq(S) cannot enumerate)" "$d" 1 "Seq\(S\) cannot be enumerated" "" SymSetIf.tla --config SymSetMin.cfg
}

run_bug_46() {
  local d="46-mod-mul-precedence-soundness"
  echo "=== 46: % parsed at same precedence as * (5 % 2 * 2 = 2 instead of 1) ==="
  run_tla_case "ModMulPrec (FP: valid x=1 violates)" "$d" 1 "Invariant 0 \(Inv\) violated" "" ModMulPrec.tla --config ModMulPrec.cfg
  run_tla_case "ModMulPrec FN (FN: violated x#1 exits 0)" "$d" 0 "Model checking complete\. No errors found" "" ModMulPrec.tla --config ModMulPrec_FN.cfg
}

run_bug_47() {
  local d="47-lazy-fcn-literal-in-record-field"
  echo "=== 47: Eager fn-literal eval in unused record field crashes ==="
  run_tla_case "Bug1LazyFuncInRecord (key 2 not in dom)" "$d" 1 "key 2 not in function domain" "" Bug1LazyFuncInRecord.tla --config Bug1LazyFuncInRecord.cfg
}

run_bug_48() {
  local d="48-mod-accepts-nonpositive-divisor"
  echo "=== 48: % accepts non-positive divisors (x % -1 = 0) ==="
  run_tla_case "Bug2Guard (silently accepts -1 % -1)" "$d" 0 "Model checking complete\. No errors found" "" Bug2Guard.tla --config Bug2Guard.cfg
  run_tla_case "Bug2NegMod (spurious x=0 then div by 0)" "$d" 1 "division by zero" "" Bug2NegMod.tla --config Bug2NegMod.cfg
}

run_bug_49() {
  local d="49-init-inv-checked-after-next-expansion"
  echo "=== 49: Safety-only BFS expands Next before checking Inv on all Init states ==="
  run_tla_case "Bug6InitInvBeforeNext (CASE crash masks Inv)" "$d" 1 "no case matched" "" Bug6InitInvBeforeNext.tla --config Bug6InitInvBeforeNext.cfg
}

run_bug_50() {
  local d="50-ltl-tableau-nested-box-explosion"
  echo "=== 50: LTL tableau explodes past 4096 nodes on nested [][] modalities ==="
  run_tla_case "NestedBoxTableau (>4096 tableau nodes)" "$d" 1 "more than 4096 tableau nodes" "" NestedBoxTableau.tla --config NestedBoxTableau.cfg --check-liveness
}

run_bug_51() {
  local d="51-init-disjunction-no-short-circuit"
  echo "=== 51: Init fails to short-circuit TRUE \\/ <error> after vars bound ==="
  run_tla_case "Bug9InitOrShortCircuit (key 2 not in dom)" "$d" 1 "key 2 not in function domain" "" Bug9InitOrShortCircuit.tla --config Bug9InitOrShortCircuit.cfg
}

BUGS=(
  "01-tuple-binder-arity-type:run_bug_01"
  "02-double-prime-accepted:run_bug_02"
  "03-sortseq-swallows-comparator-error:run_bug_03"
  "04-let-dynamic-var-capture:run_bug_04"
  "05-prime-expr-bound-var-capture:run_bug_05"
  "06-partial-prime-mutates-unprimed:run_bug_06"
  "07-cardinality-subset-signed-bound:run_bug_07"
  "08-unnamed-instance-var-capture:run_bug_08"
  "09-assume-extends-ignored:run_bug_09"
  "10-local-defs-and-instances-leak:run_bug_10"
  "11-disjunctive-fairness-conjunctive:run_bug_11"
  "12-nocfg-spec-drops-temporal:run_bug_12"
  "13-setmap-in-misparsed-as-setfilter:run_bug_13"
  "14-sweep-silent-exit-zero:run_bug_14"
  "15-bags-sqsubseteq-zero-and-overflow:run_bug_15"
  "16-proper-subset-symbolic-equal:run_bug_16"
  "17-resolve-spec-drops-param-fairness:run_bug_17"
  "18-qualified-call-by-name-capture:run_bug_18"
  "19-symmetry-trace-violates-next:run_bug_19"
  "20-operator-precedence-mismatches:run_bug_20"
  "21-refinement-ignores-abs-subscript:run_bug_21"
  "22-prime-recursive-let-function:run_bug_22"
  "23-except-out-of-domain-errors:run_bug_23"
  "24-qualified-call-temporal-init-crash:run_bug_24"
  "25-qualified-call-higher-order-arg:run_bug_25"
  "26-param-instance-nested-instance:run_bug_26"
  "27-cfg-constant-subst-builtin-set:run_bug_27"
  "28-stdlib-named-op-requires-lambda:run_bug_28"
  "29-cyclic-recursive-fcn-oom-panic:run_bug_29"
  "30-cfg-specification-named-instance:run_bug_30"
  "31-implies-in-init-next-enabled:run_bug_31"
  "32-prime-nonrec-param-let:run_bug_32"
  "33-parse-subscript-qualified-ident:run_bug_33"
  "34-parse-unchanged-nested-parens:run_bug_34"
  "35-cfg-override-op-builtin:run_bug_35"
  "36-cfg-constant-higher-order-override:run_bug_36"
  "37-wf-sf-diamond-action-crash:run_bug_37"
  "38-enabled-in-init-undefined-var:run_bug_38"
  "39-parser-paren-disables-jlist-alignment:run_bug_39"
  "40-subst-param-let-var-capture:run_bug_40"
  "41-symmetry-greedy-canonicalize-blowup:run_bug_41"
  "42-collect-temporal-drops-let-tuple-fairness:run_bug_42"
  "43-eager-let-op-violates-call-by-name:run_bug_43"
  "44-string-intersect-setminus-enumerates:run_bug_44"
  "45-symbolic-seq-member-fncall-if:run_bug_45"
  "46-mod-mul-precedence-soundness:run_bug_46"
  "47-lazy-fcn-literal-in-record-field:run_bug_47"
  "48-mod-accepts-nonpositive-divisor:run_bug_48"
  "49-init-inv-checked-after-next-expansion:run_bug_49"
  "50-ltl-tableau-nested-box-explosion:run_bug_50"
  "51-init-disjunction-no-short-circuit:run_bug_51"
)

for entry in "${BUGS[@]}"; do
  id="${entry%%:*}"
  fn="${entry##*:}"
  if matches_filter "$id"; then
    "$fn"
  fi
done

echo ""
echo "Summary: $PASS_COUNT reproduced, $FAIL_COUNT failed, $SKIP_COUNT skipped"
if [ "$FAIL_COUNT" -ne 0 ]; then
  exit 1
fi
exit 0
