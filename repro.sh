#!/usr/bin/env bash
set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TLC="${TLC:-tlc}"
TLA2SANY="${TLA2SANY:-tla2sany}"
PCAL="${PCAL:-pcal}"

VERBOSE=0
FILTERS=()
for arg in "$@"; do
  case "$arg" in
    -v|--verbose) VERBOSE=1 ;;
    -h|--help)
      cat <<'EOF'
Usage: ./repro.sh [-v|--verbose] [filter...]

Runs TLA+ / TLC / SANY / PlusCal bug reproductions in isolated temp directories.
Requires `tlc` on $PATH (override via TLC=/path/to/tlc).
Optional: uses `tla2sany` and `pcal` if present on $PATH (never required).

Examples:
  ./repro.sh              # Run all bugs
  ./repro.sh 01           # Run bug 01
  ./repro.sh 01 05 06     # Run bugs 01, 05, 06
  ./repro.sh -v simulate  # Run simulation bugs verbosely
EOF
      exit 0
      ;;
    *) FILTERS+=("$arg") ;;
  esac
done

if ! command -v "$TLC" >/dev/null 2>&1; then
  echo "ERROR: '$TLC' not found on PATH. Set TLC=/path/to/tlc or add it to PATH." >&2
  exit 2
fi

HAS_SANY=0
if command -v "$TLA2SANY" >/dev/null 2>&1; then
  HAS_SANY=1
fi

HAS_PCAL=0
if command -v "$PCAL" >/dev/null 2>&1; then
  HAS_PCAL=1
fi

TMP_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/tlaplus-bugs-repro.XXXXXX")"
BG_PIDS=()

cleanup() {
  for pid in "${BG_PIDS[@]:-}"; do
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
      kill -9 "$pid" 2>/dev/null || true
      wait "$pid" 2>/dev/null || true
    fi
  done
  rm -rf "$TMP_ROOT"
}
trap cleanup EXIT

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

run_tlc_case() {
  local label="$1"
  local bug_dir="$2"
  local expected_rc="$3"
  local expected_grep="$4"
  local java_opts="$5"
  shift 5

  local work="$TMP_ROOT/work_${PASS_COUNT}_${FAIL_COUNT}_$RANDOM"
  mkdir -p "$work/meta"
  cp "$REPO_DIR/bugs/$bug_dir"/*.tla "$REPO_DIR/bugs/$bug_dir"/*.cfg "$work/" 2>/dev/null || true

  local out rc=0
  if [ -n "$java_opts" ]; then
    local combined_opts="${JAVA_TOOL_OPTIONS:+$JAVA_TOOL_OPTIONS }$java_opts"
    out="$(cd "$work" && JAVA_TOOL_OPTIONS="$combined_opts" "$TLC" -nowarning -noGenerateSpecTE -cleanup -metadir "$work/meta" "$@" 2>&1)" || rc=$?
  else
    out="$(cd "$work" && "$TLC" -nowarning -noGenerateSpecTE -cleanup -metadir "$work/meta" "$@" 2>&1)" || rc=$?
  fi

  local ok=1
  if [ "$rc" -ne "$expected_rc" ]; then
    ok=0
  fi
  if [ -n "$expected_grep" ] && ! printf '%s\n' "$out" | grep -Eq "$expected_grep"; then
    ok=0
  fi

  if [ "$ok" -eq 1 ]; then
    printf '  [REPRODUCED] %-36s (exit=%d, expected=%d)\n' "$label" "$rc" "$expected_rc"
    PASS_COUNT=$((PASS_COUNT + 1))
  else
    printf '  [FAILED]     %-36s (exit=%d, expected=%d, pattern=%s)\n' "$label" "$rc" "$expected_rc" "$expected_grep"
    printf '%s\n' "$out" | sed 's/^/      | /'
    FAIL_COUNT=$((FAIL_COUNT + 1))
  fi
  if [ "$VERBOSE" -eq 1 ] && [ "$ok" -eq 1 ]; then
    printf '%s\n' "$out" | tail -n 12 | sed 's/^/      | /'
  fi
}

run_sany_optional() {
  local label="$1"
  local bug_dir="$2"
  local tla_file="$3"
  if [ "$HAS_SANY" -ne 1 ]; then
    return 0
  fi
  local work="$TMP_ROOT/sany_${PASS_COUNT}_${FAIL_COUNT}_$RANDOM"
  mkdir -p "$work"
  cp "$REPO_DIR/bugs/$bug_dir"/*.tla "$work/" 2>/dev/null || true
  local out rc=0
  out="$(cd "$work" && "$TLA2SANY" -error-codes "$tla_file" 2>&1)" || rc=$?
  if [ "$rc" -eq 0 ]; then
    printf '  [REPRODUCED] %-36s (tla2sany exit=0, should reject)\n' "$label"
    PASS_COUNT=$((PASS_COUNT + 1))
  else
    printf '  [FAILED]     %-36s (tla2sany exit=%d, expected=0)\n' "$label" "$rc"
    printf '%s\n' "$out" | sed 's/^/      | /'
    FAIL_COUNT=$((FAIL_COUNT + 1))
  fi
}

run_bug_01() {
  local d="01-fcn-lambda-except-eval"
  echo "=== 01: Tool OPCODE_fa ignores FcnLambdaValue.excepts ==="
  run_tlc_case "Bug1Next (FN: exits 0 on violation)" "$d" 0 "No error has been found" "" Bug1Next.tla
  run_tlc_case "Bug1Init (FP: wrong initial state)" "$d" 12 "Invariant Inv is violated" "" Bug1Init.tla
  run_tlc_case "Bug1Enabled (FP: false ENABLED)" "$d" 12 "Invariant Inv is violated" "" Bug1Enabled.tla
}

run_bug_02() {
  local d="02-lazy-value-enabled-instance"
  echo "=== 02: LazyValue cache ignores TLCStateFun bindings ==="
  run_tlc_case "Bug2FN (FN: exits 0 on ~I!Op)" "$d" 0 "No error has been found" "" Bug2FN.tla
  run_tlc_case "Bug2Min (FP: exits 12 on I!Op)" "$d" 12 "Invariant Inv is violated" "" Bug2Min.tla
  run_tlc_case "Bug2FN w/ LazyValue.off=true (exit 12)" "$d" 12 "Invariant Inv is violated" "-Dtlc2.value.impl.LazyValue.off=true" Bug2FN.tla
}

run_bug_03() {
  local d="03-liveness-fcn-lambda-except"
  echo "=== 03: Liveness OPCODE_fa drops excepts & Context ==="
  run_tlc_case "Min16LeadsToFN (FN: ~> exits 0)" "$d" 0 "No error has been found" "" Min16LeadsToFN.tla
  run_tlc_case "Min16_PropFN (FN: <> exits 0)" "$d" 0 "No error has been found" "" -config Min16_PropFN.cfg Min16.tla
  run_tlc_case "Min16_PropFP (FP: <> exits 13)" "$d" 13 "Temporal property PropFP was violated" "" -config Min16_PropFP.cfg Min16.tla
  run_tlc_case "Min16_PropCrash (undefined y)" "$d" 151 "identifier y is either undefined" "" -config Min16_PropCrash.cfg Min16.tla
}

run_bug_04() {
  local d="04-pluscal-tail-call-param-clobber"
  echo "=== 04: PlusCal tail-call parameter clobber ==="
  run_tlc_case "TestPcalTailCallFN (FN: exits 0)" "$d" 0 "No error has been found" "" TestPcalTailCallFN.tla
  if [ "$HAS_PCAL" -eq 1 ]; then
    local work="$TMP_ROOT/pcal_recheck"
    mkdir -p "$work/meta"
    sed '/\\\* BEGIN TRANSLATION/,/\\\* END TRANSLATION/d' \
      "$REPO_DIR/bugs/$d/TestPcalTailCallFN.tla" > "$work/TestPcalTailCallFN.tla"
    cp "$REPO_DIR/bugs/$d/TestPcalTailCallFN.cfg" "$work/TestPcalTailCallFN.cfg"
    local p_out p_rc=0 t_out t_rc=0
    p_out="$(cd "$work" && "$PCAL" -nocfg TestPcalTailCallFN.tla 2>&1)" || p_rc=$?
    t_out="$(cd "$work" && "$TLC" -nowarning -noGenerateSpecTE -cleanup -metadir "$work/meta" TestPcalTailCallFN.tla 2>&1)" || t_rc=$?
    if [ "$p_rc" -eq 0 ] && [ "$t_rc" -eq 0 ] && printf '%s\n' "$t_out" | grep -q "No error has been found"; then
      printf '  [REPRODUCED] %-36s (pcal+tlc exit=0, expected=12)\n' "pcal fresh translate + tlc"
      PASS_COUNT=$((PASS_COUNT + 1))
    else
      printf '  [FAILED]     %-36s (pcal_rc=%d, tlc_rc=%d)\n' "pcal fresh translate + tlc" "$p_rc" "$t_rc"
      printf '%s\n%s\n' "$p_out" "$t_out" | sed 's/^/      | /'
      FAIL_COUNT=$((FAIL_COUNT + 1))
    fi
  else
    printf '  [SKIPPED]    %-36s (pcal not on PATH; pre-translated tested)\n' "pcal fresh translate"
    SKIP_COUNT=$((SKIP_COUNT + 1))
  fi
}

run_bug_05() {
  local d="05-dfid-checkpoint-recovery-drops-init"
  echo "=== 05: DFID checkpoint recovery drops initial states ==="
  run_tlc_case "DFIDRec fresh (baseline: exits 12)" "$d" 12 "Invariant Inv is violated" "" -fp 0 -dfid 10 DFIDRec.tla

  local work="$TMP_ROOT/dfid_rec"
  mkdir -p "$work/chk_meta" "$work/rec_meta"
  cp "$REPO_DIR/bugs/$d/DFIDRec.tla" "$REPO_DIR/bugs/$d/DFIDRec.cfg" "$work/"
  local combined_opts="${JAVA_TOOL_OPTIONS:+$JAVA_TOOL_OPTIONS }-Dtlc2.TLCGlobals.chkpt=1"
  (cd "$work" && exec env JAVA_TOOL_OPTIONS="$combined_opts" "$TLC" -fp 0 -dfid 10 -nowarning -noGenerateSpecTE -metadir "$work/chk_meta" DFIDRec.tla > "$work/chk.log" 2>&1) &
  local pid=$!
  BG_PIDS+=("$pid")
  local waited=0
  while [ "$waited" -lt 150 ]; do
    if grep -q "Checkpointing completed" "$work/chk.log" 2>/dev/null; then
      kill -9 "$pid" 2>/dev/null || true
      wait "$pid" 2>/dev/null || true
      break
    fi
    sleep 0.05
    waited=$((waited + 1))
  done
  local chkdir
  chkdir="$(find "$work/chk_meta" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
  if [ -z "$chkdir" ]; then
    printf '  [FAILED]     %-36s (no checkpoint dir created)\n' "DFIDRec recover (FN)"
    cat "$work/chk.log" | sed 's/^/      | /'
    FAIL_COUNT=$((FAIL_COUNT + 1))
    return
  fi
  local out rc=0
  out="$(cd "$work" && "$TLC" -fp 0 -dfid 10 -recover "$chkdir" -nowarning -noGenerateSpecTE -cleanup -metadir "$work/rec_meta" DFIDRec.tla 2>&1)" || rc=$?
  if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q "only 0 of them require further exploration" && printf '%s\n' "$out" | grep -q "No error has been found"; then
    printf '  [REPRODUCED] %-36s (recover exit=0, expected=12)\n' "DFIDRec recover (FN)"
    PASS_COUNT=$((PASS_COUNT + 1))
  else
    printf '  [FAILED]     %-36s (recover exit=%d, expected=0)\n' "DFIDRec recover (FN)" "$rc"
    printf '%s\n' "$out" | sed 's/^/      | /'
    FAIL_COUNT=$((FAIL_COUNT + 1))
  fi
}

run_bug_06() {
  local d="06-liveness-checkpoint-recovery-drops-queued"
  echo "=== 06: Liveness checkpoint recovery drops queued states ==="
  run_tlc_case "LiveRecover fresh (baseline: exits 13)" "$d" 13 "Temporal property Prop was violated" "" -workers 1 -fp 0 -seed 1 LiveRecover.tla

  local work="$TMP_ROOT/live_rec"
  mkdir -p "$work/chk_meta" "$work/rec_meta"
  cp "$REPO_DIR/bugs/$d/LiveRecover.tla" "$REPO_DIR/bugs/$d/LiveRecover.cfg" "$work/"
  local combined_opts="${JAVA_TOOL_OPTIONS:+$JAVA_TOOL_OPTIONS }-Dtlc2.TLCGlobals.chkpt=1"
  (cd "$work" && exec env JAVA_TOOL_OPTIONS="$combined_opts" "$TLC" -workers 1 -fp 0 -seed 1 -nowarning -noGenerateSpecTE -metadir "$work/chk_meta" LiveRecover.tla > "$work/chk.log" 2>&1) &
  local pid=$!
  BG_PIDS+=("$pid")
  local waited=0
  while [ "$waited" -lt 200 ]; do
    if grep -q "Checkpointing completed" "$work/chk.log" 2>/dev/null; then
      kill -9 "$pid" 2>/dev/null || true
      wait "$pid" 2>/dev/null || true
      break
    fi
    sleep 0.05
    waited=$((waited + 1))
  done
  local chkdir
  chkdir="$(find "$work/chk_meta" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
  if [ -z "$chkdir" ]; then
    printf '  [FAILED]     %-36s (no checkpoint dir created)\n' "LiveRecover recover (FN)"
    cat "$work/chk.log" | sed 's/^/      | /'
    FAIL_COUNT=$((FAIL_COUNT + 1))
    return
  fi
  local out rc=0
  out="$(cd "$work" && "$TLC" -workers 1 -fp 0 -seed 1 -recover "$chkdir" -nowarning -noGenerateSpecTE -cleanup -metadir "$work/rec_meta" LiveRecover.tla 2>&1)" || rc=$?
  if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q "No error has been found"; then
    printf '  [REPRODUCED] %-36s (recover exit=0, expected=13)\n' "LiveRecover recover (FN)"
    PASS_COUNT=$((PASS_COUNT + 1))
  else
    printf '  [FAILED]     %-36s (recover exit=%d, expected=0)\n' "LiveRecover recover (FN)" "$rc"
    printf '%s\n' "$out" | sed 's/^/      | /'
    FAIL_COUNT=$((FAIL_COUNT + 1))
  fi
}

run_bug_07() {
  local d="07-multiarg-fcn-arity-check"
  echo "=== 07: Multi-arg function & EXCEPT omit tuple arity check ==="
  run_tlc_case "TestFcnArity (bogus Next transition)" "$d" 12 "Invariant Inv is violated" "" TestFcnArity.tla
  run_tlc_case "InvNat (out-of-domain F[<<1,2,3>>])" "$d" 0 "No error has been found" "" -config TestFcnArityAll_InvNat.cfg TestFcnArityAll.tla
  run_tlc_case "InvLazy (out-of-domain finite fcn)" "$d" 0 "No error has been found" "" -config TestFcnArityAll_InvLazy.cfg TestFcnArityAll.tla
  run_tlc_case "InvExcept (out-of-domain EXCEPT)" "$d" 0 "No error has been found" "" -config TestFcnArityAll_InvExcept.cfg TestFcnArityAll.tla
  run_tlc_case "InvEnabled (false ENABLED)" "$d" 12 "Invariant InvEnabled is violated" "" -config TestFcnArityAll_InvEnabled.cfg TestFcnArityAll.tla
  run_tlc_case "InvRcd (baseline FcnRcdValue rejects)" "$d" 75 "not in the domain" "" -config TestFcnArityAll_InvRcd.cfg TestFcnArityAll.tla
  run_tlc_case "InvShort (ArrayIndexOutOfBounds)" "$d" 75 "Index 1 out of bounds" "" -config TestFcnArityAll_InvShort.cfg TestFcnArityAll.tla
}

run_bug_08() {
  local d="08-set-comprehension-tuple-arity"
  echo "=== 08: Set comprehension tuple cast & arity bugs ==="
  run_tlc_case "InvArity (drops 3rd tuple element)" "$d" 0 "No error has been found" "" TupleBug.tla
  run_tlc_case "InvMismatch (S1 = S2 diverges)" "$d" 75 "element of a set of 2-tuples" "" -config TupleBug_InvMismatch.cfg TupleBug.tla
  run_tlc_case "InvFcnCast (ClassCastException)" "$d" 75 "cannot be cast to" "" -config TupleBug_InvFcnCast.cfg TupleBug.tla
  run_tlc_case "InvShort (ArrayIndexOutOfBounds)" "$d" 75 "Index 1 out of bounds" "" -config TupleBug_InvShort.cfg TupleBug.tla
  run_tlc_case "InvForallFcn (ContextEnumerator)" "$d" 75 "Argument mismatch" "" -config TupleBug_InvForallFcn.cfg TupleBug.tla
}

run_bug_09() {
  local d="09-sany-temporal-box-diamond-bypass"
  echo "=== 09: SANY [] / <> action check bypassed by LET & LABEL ==="
  run_tlc_case "SanyTemp (accepts []<>(LET ...))" "$d" 0 "No error has been found" "" SanyTemp.tla
  run_sany_optional "SanyTemp (tla2sany)" "$d" SanyTemp.tla
}

run_bug_10() {
  local d="10-sany-except-at-selector-level"
  echo "=== 10: SANY AtNode ignores EXCEPT selector level (@' / UNCHANGED @) ==="
  run_tlc_case "SanyAt (accepts @' & UNCHANGED @)" "$d" 0 "No error has been found" "" SanyAt.tla
  run_sany_optional "SanyAt (tla2sany)" "$d" SanyAt.tla
}

run_bug_11() {
  local d="11-sany-assume-constant-temporal-inst"
  echo "=== 11: SANY AssumeNode dead code allows temporal INSTANCE ==="
  run_tlc_case "AssumeTemp (accepts C <- [](x=0))" "$d" 0 "No error has been found" "" AssumeTemp.tla
  run_sany_optional "AssumeTemp (tla2sany)" "$d" AssumeTemp.tla
}

run_bug_12() {
  local d="12-sany-higher-order-lambda-let-level"
  echo "=== 12: SANY higher-order level check bypassed via LAMBDA/LET ==="
  run_tlc_case "TestSanyHO Next (crashes at runtime)" "$d" 75 "either undefined or not an operator" "" TestSanyHO.tla
  run_tlc_case "TestSanyHO P9 (crashes in liveness)" "$d" 255 "encountered a temporal formula" "" -config TestSanyHO_P9.cfg TestSanyHO.tla
  run_sany_optional "TestSanyHO (tla2sany)" "$d" TestSanyHO.tla
}

run_bug_13() {
  local d="13-liveness-dfspostfix-bogus-trace"
  echo "=== 13: LiveWorker.dfsPostFix ignores EAAction on backtrack ==="
  run_tlc_case "LiveBT (bogus trace & missing prop)" "$d" 13 "Temporal properties were violated" "" -fp 0 LiveBT.tla
  run_tlc_case "LiveBT w/ -ea (AssertionError)" "$d" 1 "AssertionError: Failed to determine property|Failed to determine property" "-ea" -fp 0 LiveBT.tla
}

run_bug_14() {
  local d="14-liveness-bfspostfix-ignores-tidx"
  echo "=== 14: LiveWorker.bfsPostFix ignores tableau index (tidx) ==="
  run_tlc_case "LiveBfsTidx (bogus trace & missing prop)" "$d" 13 "Temporal properties were violated" "" -fp 0 -workers 1 LiveBfsTidx.tla
  run_tlc_case "LiveBfsTidx w/ -ea (AssertionError)" "$d" 1 "Failed to determine property" "-ea" -fp 0 -workers 1 LiveBfsTidx.tla
}

run_bug_15() {
  local d="15-liveness-disj-dnf-mixed-level"
  echo "=== 15: LNDisj.toDNF merges Action & Temporal disjuncts ==="
  run_tlc_case "MixedTemporalDisj (crashes exit 255)" "$d" 255 "Temporal formulas containing actions must be of forms" "" MixedTemporalDisj.tla
}

run_bug_16() {
  local d="16-liveness-lazy-temporal-param"
  echo "=== 16: Liveness.astToLiveAppl fails on LazyValue temporal arg ==="
  run_tlc_case "LazyTemporalParam (rejects Op(<>P))" "$d" 255 "TLC cannot handle the temporal formula" "" LazyTemporalParam.tla
}

run_bug_17() {
  local d="17-naturals-divide-floor-overflow"
  echo "=== 17: Naturals.Divide wrong floor div & MIN_INT overflow ==="
  run_tlc_case "NatDivSimple (violates div axiom)" "$d" 151 "InvAxiom is equal to FALSE" "" NatDivSimple.tla
  run_tlc_case "NatDivBug overflow (silent wrap)" "$d" 0 "No error has been found" "" -config NatDivOverflow.cfg NatDivBug.tla
}

run_bug_18() {
  local d="18-tlc-tostring-unnormalized"
  echo "=== 18: TLC!ToString omits deepNormalize() ==="
  run_tlc_case "ToStringBug Inv2 (fails exit 12)" "$d" 12 "Invariant Inv2 is violated" "" ToStringBug.tla
  run_tlc_case "ToStringBug Inv1 (passes order-dep)" "$d" 0 "No error has been found" "" -config ToStringBug_Inv1.cfg ToStringBug.tla
}

run_bug_19() {
  local d="19-json-module-record-array-object"
  echo "=== 19: Json module override bugs ==="
  run_tlc_case "JsonBug InvRec (unnormalized record)" "$d" 12 "Invariant InvRec is violated" "" JsonBug.tla
  run_tlc_case "JsonBug InvObj (0-indexed vs array)" "$d" 151 "InvObj is equal to FALSE" "" -config JsonBug_InvObj.cfg JsonBug.tla
  run_tlc_case "JsonBug InvArr (returns JSON obj)" "$d" 151 "InvArr is equal to FALSE" "" -config JsonBug_InvArr.cfg JsonBug.tla
  run_tlc_case "JsonBug InvArrRec (RecordValue crash)" "$d" 75 "unsupported value type" "" -config JsonBug_InvArrRec.cfg JsonBug.tla
}

run_bug_20() {
  local d="20-bags-module-npe-union-sqsubseteq"
  echo "=== 20: Bags.java override bugs ==="
  run_tlc_case "BagsNPE (CopiesIn NullPointerException)" "$d" 75 "Cannot read field \"values\"" "" BagsNPE.tla
  run_tlc_case "BagsUnionBug (singleton bypass)" "$d" 0 "No error has been found" "" BagsUnionBug.tla
  run_tlc_case "BagsSqSub InvZero (0-count domain)" "$d" 151 "InvZero is equal to FALSE" "" -config BagsSqSub_InvZero.cfg BagsSqSub.tla
  run_tlc_case "BagsSqSub InvOverflow (32-bit wrap)" "$d" 151 "InvOverflow is equal to FALSE" "" -config BagsSqSub_InvOverflow.cfg BagsSqSub.tla
  run_tlc_case "BagsSqSub InvBagIn (vs BagToSet)" "$d" 151 "InvBagIn is equal to FALSE" "" -config BagsSqSub_InvBagIn.cfg BagsSqSub.tla
}

run_bug_21() {
  local d="21-simulate-liveness-eaaction-false-positive"
  echo "=== 21: Simulation LiveCheck1 false positive on LTL tautologies ==="
  run_tlc_case "MinSimBug BFS (baseline: exits 0)" "$d" 0 "No error has been found" "" MinSimBug.tla
  run_tlc_case "MinSimBug simulate (FP: exits 13)" "$d" 13 "Temporal properties were violated" "" -simulate num=50 -seed 1 MinSimBug.tla
  run_tlc_case "MinSimReal simulate (FP: exits 13)" "$d" 13 "Temporal properties were violated" "" -simulate num=50 -seed 1 MinSimReal.tla
}

run_bug_22() {
  local d="22-simulate-liveness-statetrace-misattr"
  echo "=== 22: Simulation StateTraceResolver corrupts trace & blames valid prop ==="
  run_tlc_case "StateTraceMisattr BFS (PropViolated)" "$d" 13 "Temporal property PropViolated was violated" "" StateTraceMisattr.tla
  run_tlc_case "StateTraceMisattr sim (PropActuallyHolds)" "$d" 13 "Temporal property PropActuallyHolds was violated" "" -simulate num=20 -seed 1 StateTraceMisattr.tla
}

run_bug_23() {
  local d="23-cdot-action-composition-soundness"
  echo "=== 23: Tool OPCODE_cdot drops transitions & leaks s0 ==="
  run_tlc_case "CdotMin Base (baseline: exits 12)" "$d" 12 "Invariant Inv is violated" "-Dtlc2.tool.impl.Tool.cdot=true" -config Cdot_Base.cfg CdotMin.tla
  run_tlc_case "CdotMin NextLHS (FN: exits 0)" "$d" 0 "No error has been found" "-Dtlc2.tool.impl.Tool.cdot=true" CdotMin.tla
  run_tlc_case "CdotMin NextRHS (bogus Deadlock)" "$d" 11 "Deadlock reached" "-Dtlc2.tool.impl.Tool.cdot=true" -config Cdot_RHS.cfg CdotMin.tla
  run_tlc_case "CdotEnMin InvEnBase (baseline: exits 0)" "$d" 0 "No error has been found" "-Dtlc2.tool.impl.Tool.cdot=true" -config Cdot_InvEnBase.cfg CdotEnMin.tla
  run_tlc_case "CdotEnMin InvEnRHS (ENABLED false)" "$d" 12 "Invariant InvEnRHS is violated" "-Dtlc2.tool.impl.Tool.cdot=true" -config Cdot_InvEnRHS.cfg CdotEnMin.tla
}

run_bug_24() {
  local d="24-specprocessor-subs-empty-instance-with"
  echo "=== 24: SpecProcessor subs.isEmpty() rejects INSTANCE WITH wrappers ==="
  run_tlc_case "MainSP DirectWF (baseline: exits 0)" "$d" 0 "No error has been found" "" -config SP_DirectWF.cfg MainSP.tla
  run_tlc_case "MainSP WrapWF (rejects WF_v)" "$d" 255 "does not specify the primed value" "" MainSP.tla
  run_tlc_case "MainSP DirectS (baseline: exits 13)" "$d" 13 "Temporal property PropLive was violated" "" -config SP_DirectS.cfg MainSP.tla
  run_tlc_case "MainSP WrapS (missing Init)" "$d" 151 "did not specify the initial state predicate" "" -config SP_WrapS.cfg MainSP.tla
  run_tlc_case "MainSP ActDirect (baseline: exits 13)" "$d" 13 "Action property .* is violated" "" -config SP_ActDirect.cfg MainSP.tla
  run_tlc_case "MainSP ActWrap (wrong formula format)" "$d" 255 "Temporal formulas containing actions" "" -config SP_ActWrap.cfg MainSP.tla
}

run_bug_25() {
  local d="25-oplambdavalue-drops-primed-enabled-instance"
  echo "=== 25: OpLambdaValue.eval drops EvalControl.Primed ==="
  run_tlc_case "OuterSwap61 Next (FN: exits 0)" "$d" 0 "No error has been found" "" OuterSwap61.tla
  run_tlc_case "OuterSwap61 LazyValue.off (still FN: 0)" "$d" 0 "No error has been found" "-Dtlc2.value.impl.LazyValue.off=true" OuterSwap61.tla
  run_tlc_case "OuterSwap61 SwapPure (baseline: 12)" "$d" 12 "Invariant Inv is violated" "" -config SwapPure.cfg OuterSwap61.tla
  run_tlc_case "SinglePrimeLamFN (crashes exit 75)" "$d" 75 "identifier v is either undefined" "" SinglePrimeLamFN.tla
}

run_bug_26() {
  local d="26-simulate-livecheck1-drops-stuttering-and-suffix"
  echo "=== 26: LiveCheck1 simulation drops step-0 stutter & revisit suffix ==="
  run_tlc_case "SimTabWF BFS (baseline: exits 13)" "$d" 13 "Temporal property Prop was violated" "" SimTabWF.tla
  run_tlc_case "SimTabWF simulate (FN: exits 0)" "$d" 0 "traces generated" "" -workers 1 -simulate num=5 -depth 5 SimTabWF.tla
  run_tlc_case "SimSuffixDropWF BFS (baseline: 13)" "$d" 13 "Temporal property Prop was violated" "" SimSuffixDropWF.tla
  run_tlc_case "SimSuffixDropWF sim seed=2 (FN: 0)" "$d" 0 "traces generated" "" -workers 1 -simulate num=1 -depth 200 -seed 2 SimSuffixDropWF.tla
}

run_bug_27() {
  local d="27-simulate-experimental-liveness-drops-terminal-stutter"
  echo "=== 27: LiveCheck.checkTrace omits terminal-state stuttering ==="
  run_tlc_case "ExpSimWF BFS (baseline: exits 13)" "$d" 13 "Temporal property Prop was violated" "" ExpSimWF.tla
  run_tlc_case "ExpSimWF default sim (baseline: 13)" "$d" 13 "Temporal property Prop was violated" "" -workers 1 -simulate num=2 -depth 4 ExpSimWF.tla
  run_tlc_case "ExpSimWF experimentalLiveness (FN: 0)" "$d" 0 "traces generated" "-Dtlc2.tool.Simulator.experimentalLiveness=true" -workers 1 -simulate num=2 -depth 4 ExpSimWF.tla
}

run_bug_28() {
  local d="28-flat-primed-fcn-apply-evaluates-unprimed"
  echo "=== 28: Flat ([i \\in S |-> e])'[k] evaluates in unprimed s0 ==="
  run_tlc_case "FlatFcnPrimeAll NextFN BFS (FN: 0)" "$d" 0 "No error has been found" "" FlatFcnPrimeAll.tla
  run_tlc_case "FlatFcnPrimeAll NextFN DFID (FN: 0)" "$d" 0 "No error has been found" "" -dfid 5 FlatFcnPrimeAll.tla
  run_tlc_case "FlatFcnPrimeAll NextFN sim (FN: 0)" "$d" 0 "traces generated" "" -simulate num=5 FlatFcnPrimeAll.tla
  run_tlc_case "FlatFcnPrimeAll NextEnFN (FN: 0)" "$d" 0 "No error has been found" "" -config FlatFcnPrimeAll_NextEnFN.cfg FlatFcnPrimeAll.tla
  run_tlc_case "FlatFcnPrimeAll NextFP (bogus 12)" "$d" 12 "Invariant Inv is violated" "" -config FlatFcnPrimeAll_NextFP.cfg FlatFcnPrimeAll.tla
}

run_bug_29() {
  local d="29-dfid-skips-postcondition-and-nonext"
  echo "=== 29: DFIDModelChecker skips POSTCONDITION & no-NEXT check ==="
  run_tlc_case "PostDFIDMin BFS (baseline: exits 10)" "$d" 10 "Postcondition PostFalse .* is false" "" PostDFIDMin.tla
  run_tlc_case "PostDFIDMin simulate (baseline: 10)" "$d" 10 "Postcondition PostFalse .* is false" "" -simulate num=5 -seed 1 PostDFIDMin.tla
  run_tlc_case "PostDFIDMin DFID (FN: exits 0)" "$d" 0 "No error has been found" "" -dfid 10 PostDFIDMin.tla
  run_tlc_case "PostDFIDInitOnly BFS (baseline: 75)" "$d" 75 "No next state actions defined" "" -deadlock PostDFIDInitOnly.tla
  run_tlc_case "PostDFIDInitOnly DFID (FN: exits 0)" "$d" 0 "No error has been found" "" -deadlock -dfid 5 PostDFIDInitOnly.tla
}

run_bug_30() {
  local d="30-simulate-constraint-false-deadlock"
  echo "=== 30: SimulationWorker false-positive Deadlock on CONSTRAINT ==="
  run_tlc_case "ConstrNoExt BFS (baseline: exits 0)" "$d" 0 "No error has been found" "" ConstrNoExt.tla
  run_tlc_case "ConstrNoExt DFID (baseline: exits 0)" "$d" 0 "No error has been found" "" -dfid 10 ConstrNoExt.tla
  run_tlc_case "ConstrNoExt sim (FP Deadlock: 11)" "$d" 11 "Deadlock reached" "" -simulate num=5 -seed 1 ConstrNoExt.tla
  run_tlc_case "ActConstr BFS (baseline: exits 0)" "$d" 0 "No error has been found" "" -config ActConstrDeadlockMin.cfg ConstrNoExt.tla
  run_tlc_case "ActConstr sim (FP Deadlock: 11)" "$d" 11 "Deadlock reached" "" -simulate num=5 -seed 1 -config ActConstrDeadlockMin.cfg ConstrNoExt.tla
}

run_bug_31() {
  local d="31-fp64-string-utf16-high-byte-collision"
  echo "=== 31: FP64.Extend(String) drops high UTF-16 byte (& 0xFF) ==="
  run_tlc_case "FpAsciiUnicode (FN: \"A\" == \"Ł\" exits 0)" "$d" 0 "No error has been found" "" FpAsciiUnicode.tla
}

run_bug_32() {
  local d="32-liveness-view-symm-drops-fair-edge"
  echo "=== 32: TableauLiveChecker drops fair edge under VIEW / SYMMETRY ==="
  run_tlc_case "BisimViewLiveness (VIEW V: FN exits 0)" "$d" 0 "No error has been found" "" BisimViewLiveness.tla
  run_tlc_case "BisimViewLiveness_NoView (baseline: 13)" "$d" 13 "Temporal property Prop was violated" "" -config BisimViewLiveness_NoView.cfg BisimViewLiveness.tla
  run_tlc_case "M (SYMMETRY Sym: FN exits 0)" "$d" 0 "No error has been found" "" M.tla
}

run_bug_33() {
  local d="33-sany-thm-assump-level-weights-typo"
  echo "=== 33: ThmOrAssumpDefNode.levelCheck typo drops INSTANCE param weights ==="
  run_tlc_case "ThmWeightNext (NPE crash exit 75)" "$d" 75 "NullPointerException" "" ThmWeightNext.tla
  run_tlc_case "ThmWeightLive (stuttering <> exit 13)" "$d" 13 "Temporal property PropLive was violated" "" ThmWeightLive.tla
  run_tlc_case "ThmWeightSet ({I([](x=0))!T} exit 0)" "$d" 0 "No error has been found" "" ThmWeightSet.tla
  run_sany_optional "ThmWeightNext (tla2sany)" "$d" ThmWeightNext.tla
  run_sany_optional "ThmWeightLive (tla2sany)" "$d" ThmWeightLive.tla
  run_sany_optional "ThmWeightSet (tla2sany)" "$d" ThmWeightSet.tla
}

run_bug_34() {
  local d="34-liveness-printtrace-backwards-stuttering"
  echo "=== 34: LiveWorker.printTrace prints duplicate State 4 & backwards State 3: Stuttering ==="
  local work="$TMP_ROOT/work_live_stutter_34"
  mkdir -p "$work/meta"
  cp "$REPO_DIR/bugs/$d"/*.tla "$REPO_DIR/bugs/$d"/*.cfg "$work/"
  local out rc=0
  out="$(cd "$work" && "$TLC" -fp 0 -nowarning -noGenerateSpecTE -cleanup -metadir "$work/meta" LiveStutterTrace.tla 2>&1)" || rc=$?
  if [ "$rc" -eq 13 ] && printf '%s\n' "$out" | grep -q "State 4:" && printf '%s\n' "$out" | grep -q "State 3: Stuttering"; then
    printf '  [REPRODUCED] %-36s (exit=%d, expected=%d)\n' "LiveStutterTrace -fp 0 (backwards stutter)" "$rc" 13
    PASS_COUNT=$((PASS_COUNT + 1))
  else
    printf '  [FAILED]     %-36s (exit=%d, expected=%d)\n' "LiveStutterTrace -fp 0 (backwards stutter)" "$rc" 13
    printf '%s\n' "$out" | sed 's/^/      | /'
    FAIL_COUNT=$((FAIL_COUNT + 1))
  fi
  if [ "$VERBOSE" -eq 1 ]; then
    printf '%s\n' "$out" | tail -n 12 | sed 's/^/      | /'
  fi
}

run_bug_35() {
  local d="35-symmetry-getperms-classcast"
  echo "=== 35: Tool.getSymmetryPerms ClassCastException on INSTANCE/LET/Label ==="
  run_tlc_case "SymInst (SubstInNode ClassCastException)" "$d" 255 "SubstInNode cannot be cast to class tla2sany\.semantic\.OpApplNode" "" SymInst.tla
  run_tlc_case "SymLet (LetInNode ClassCastException)" "$d" 255 "LetInNode cannot be cast to class tla2sany\.semantic\.OpApplNode" "" SymLet.tla
  run_tlc_case "SymLabel (LabelNode ClassCastException)" "$d" 255 "LabelNode cannot be cast to class tla2sany\.semantic\.OpApplNode" "" SymLabel.tla
}

run_bug_36() {
  local d="36-symmetry-empty-set-negative-cap"
  echo "=== 36: MVPerms.permutationSubgroup negative Set cap on SYMMETRY {} ==="
  run_tlc_case "SymEmpty (SYMMETRY {} IllegalArgument)" "$d" 255 "IllegalArgumentException" "" SymEmpty.tla
}

run_bug_37() {
  local d="37-sequences-seq-member-non-tuple-fcn"
  echo "=== 37: Sequences.member throws EvalException on non-1..n int functions ==="
  run_tlc_case "SeqMemFcnMin (0..1 \\notin Seq({1}))" "$d" 75 "Attempted to check if the value:" "" SeqMemFcnMin.tla
}

run_bug_38() {
  local d="38-symbol-lookup-arity-literal-op"
  echo "=== 38: SymbolNodeValueLookupProvider ignores arity on literal-body ops ==="
  run_tlc_case "BagOfAllLitOp (F(k)==1 crashes exit 75)" "$d" 75 "first argument of BagOfAll should be an operator" "" BagOfAllLitOp.tla
  run_tlc_case "EmptyBagCrash (F(k)==\"a\" on EmptyBag)" "$d" 75 "first argument of BagOfAll should be an operator" "" -config BagOfAllLitOp.cfg EmptyBagCrash.tla
  run_tlc_case "OuterM (INSTANCE WITH ConstOne crash)" "$d" 75 "first argument of BagOfAll should be an operator" "" -config BagOfAllLitOp.cfg OuterM.tla
  run_tlc_case "BagOfAllLitOpOk (baseline F(k)==0+1: 0)" "$d" 0 "No error has been found" "" BagOfAllLitOpOk.tla
}

run_bug_39() {
  local d="39-domain-eager-fcn-body-eval"
  echo "=== 39: OPCODE_domain omits KeepLazy, eagerly evaluating finite function bodies ==="
  run_tlc_case "TlcDomainLazy (finite DOMAIN crashes 75)" "$d" 75 "Attempted to evaluate a CASE with no conditions true" "" TlcDomainLazy.tla
  run_tlc_case "DomainLazyNat (control Nat stays lazy)" "$d" 12 "Invariant Inv is violated" "" DomainLazyNat.tla
}

run_bug_40() {
  local d="40-next-state-disj-no-short-circuit"
  echo "=== 40: getNextStates OPCODE_lor does not short-circuit pure state predicates ==="
  run_tlc_case "TlcRecDisjNoShortCircuit (Next crashes 75)" "$d" 75 "no element of S satisfied P" "" TlcRecDisjNoShortCircuit.tla
  run_tlc_case "TlcRecDisjInInv (control Inv passes 0)" "$d" 0 "No error has been found" "" TlcRecDisjInInv.tla
}

BUGS=(
  "01-fcn-lambda-except-eval:run_bug_01"
  "02-lazy-value-enabled-instance:run_bug_02"
  "03-liveness-fcn-lambda-except:run_bug_03"
  "04-pluscal-tail-call-param-clobber:run_bug_04"
  "05-dfid-checkpoint-recovery-drops-init:run_bug_05"
  "06-liveness-checkpoint-recovery-drops-queued:run_bug_06"
  "07-multiarg-fcn-arity-check:run_bug_07"
  "08-set-comprehension-tuple-arity:run_bug_08"
  "09-sany-temporal-box-diamond-bypass:run_bug_09"
  "10-sany-except-at-selector-level:run_bug_10"
  "11-sany-assume-constant-temporal-inst:run_bug_11"
  "12-sany-higher-order-lambda-let-level:run_bug_12"
  "13-liveness-dfspostfix-bogus-trace:run_bug_13"
  "14-liveness-bfspostfix-ignores-tidx:run_bug_14"
  "15-liveness-disj-dnf-mixed-level:run_bug_15"
  "16-liveness-lazy-temporal-param:run_bug_16"
  "17-naturals-divide-floor-overflow:run_bug_17"
  "18-tlc-tostring-unnormalized:run_bug_18"
  "19-json-module-record-array-object:run_bug_19"
  "20-bags-module-npe-union-sqsubseteq:run_bug_20"
  "21-simulate-liveness-eaaction-false-positive:run_bug_21"
  "22-simulate-liveness-statetrace-misattr:run_bug_22"
  "23-cdot-action-composition-soundness:run_bug_23"
  "24-specprocessor-subs-empty-instance-with:run_bug_24"
  "25-oplambdavalue-drops-primed-enabled-instance:run_bug_25"
  "26-simulate-livecheck1-drops-stuttering-and-suffix:run_bug_26"
  "27-simulate-experimental-liveness-drops-terminal-stutter:run_bug_27"
  "28-flat-primed-fcn-apply-evaluates-unprimed:run_bug_28"
  "29-dfid-skips-postcondition-and-nonext:run_bug_29"
  "30-simulate-constraint-false-deadlock:run_bug_30"
  "31-fp64-string-utf16-high-byte-collision:run_bug_31"
  "32-liveness-view-symm-drops-fair-edge:run_bug_32"
  "33-sany-thm-assump-level-weights-typo:run_bug_33"
  "34-liveness-printtrace-backwards-stuttering:run_bug_34"
  "35-symmetry-getperms-classcast:run_bug_35"
  "36-symmetry-empty-set-negative-cap:run_bug_36"
  "37-sequences-seq-member-non-tuple-fcn:run_bug_37"
  "38-symbol-lookup-arity-literal-op:run_bug_38"
  "39-domain-eager-fcn-body-eval:run_bug_39"
  "40-next-state-disj-no-short-circuit:run_bug_40"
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
