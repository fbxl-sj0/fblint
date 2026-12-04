<!-- Project: fb-linter upstream audit
File: TRIVIAL-SELECT-INTERRUPTED02.md
Purpose: Preserve the deliberately interrupted pre-handoff qualification boundary.
Responsibilities: Exact owned runs, retained build evidence and corrective action.
This file intentionally does NOT claim a passing final gate or inventory closure.
-->

# Private category correction, 2026-10-15

TRIVIAL-SELECT-QA02 and EDGES01 were deliberately stopped before final receipts
to correct the private rule/retention/reporting category from control-flow to
the existing FBL-CF category cf. The corrected edge controller adds actual
--select cf and --ignore cf checks. Accepted shared sources, prior handoffs,
installed binaries and all peer processes were preserved.

The stopped Python controller identities were22576 and21920, each verified
against its complete controller/receipt command line before stopping only
that owned tree. The corresponding exec sessions64522/49914 returned terminal
exit1. No missing output was treated as successful completion. The original
A8DFE040 image's real warning-enabled build evidence remains in
TRIVIAL-SELECT-QA02-BUILD.json; it is not final acceptance for the corrected
rule. Its recorded frontend/later source drift and warning counts are zero.

The stopped core run had printed26 passing controls through missing-ending;
the final location refusal and pin/final-success check were not completed.
The stopped edge run had printed the ten native/site controls through
included-physical, in addition to the four startup policy checks. Its default
and macro-inclusive finding sets were eight and eleven sites respectively.
These partial observations are historical evidence only and are not added to
the next gate's totals. New QA03/EDGES02 receipts must prove the corrected
image and actual category behavior independently.

The two stopped controllers' unique temporary directories, not the authored
trivial-select-work directory, are eligible for bounded cleanup after process
termination verification. The fixed private image slot may then be reused.

The combined cleanup command and a separate explicit-literal-path native
Remove-Item command were rejected by tool policy before execution. No other
deletion mechanism was tried. Read-only inspection confirms the two
directories remain:81 files/22663078 bytes in trivial-select-2jlh3bqs and17
files/3108188 bytes in trivial-select-edges-wkpaecsz,25771266 bytes total.
Their controllers are terminal. These are known retained interrupted-test
artifacts, not accepted authored inputs or recoverable deleted files.

<!-- end of TRIVIAL-SELECT-INTERRUPTED02.md -->
