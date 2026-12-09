# 14: `--sweep` silently exits `0` on invariant, liveness, deadlock, property, and limit failures

- **Category:** Soundness Bug (CLI Silent Failure Suppression; unique to `tla-rs`)

## Summary

Running `tla ... --sweep "N=1;2;3"` executes the model checker for each constant value, but `run_sweep` only flags `any_error = true` when `stats.violation_count > 0`. Without `--continue`, an invariant violation leaves `violation_count == 0`, and `Deadlock`, `LivenessViolation`, `PropertyViolation`, and limit errors never increment `violation_count`, so `--sweep` prints only a summary table and silently exits `0` on failing runs.

## Reproduction

```bash
# Single run detects invariant violation (exits 1):
tla SweepBugMin.tla --config SweepBugMin.cfg -c N=3

# --sweep hides the invariant failure and exits 0:
tla SweepBugMin.tla --config SweepBugMin.cfg --sweep "N=1;2;3"

# Single liveness run detects violation (exits 1):
tla SweepDeadlockMin.tla --config SweepDeadlockMin.cfg --check-liveness -c N=1

# --sweep hides the liveness failure and exits 0:
tla SweepDeadlockMin.tla --config SweepDeadlockMin.cfg --check-liveness --sweep "N=1;2"
```

## Expected vs Actual

- **Expected:** Both `--sweep` runs must report the invariant/liveness violation and exit non-zero (`1`).
- **Actual (`tla-rs`):** Both `--sweep` runs print only stats rows (`3 | 3 | 2 | 3 | 0.000s`) with no violation notice and exit **`0`**.

## Root Cause

`extract_stats` (`src/main.rs`:161-176) returns `Some(stats)` for `MaxStatesExceeded`, `MaxDepthExceeded`, `MaxTimeExceeded`, `LivenessError`, `InvariantViolation`, `LivenessViolation`, `Deadlock`, and `PropertyViolation`, and `run_sweep` (`src/main.rs`:246-290) only sets `any_error = true` when `stats.violation_count > 0` (line 273), returning `ExitCode::SUCCESS` (`0`).
