<!--
    Project: fb-linter
    File: AUDIT-TREE-MIGRATION.md
    Purpose: Record consolidation of the retired audit tree into C:\fblint.
    Responsibilities: Recovery locations, merge decisions and verification limits.
    This file intentionally does NOT approve a release or close unfinished rules.
-->

# Audit tree consolidation

`C:\fblint` is the only working tree. `E:\fblint-audit-active` was removed
after the preservation checks and deletion dry run passed. Removal of 17,687
files, 739,490,861 logical bytes, and three safely unlinked SDK junctions is
recorded in `AUDIT-TREE-MIGRATION-REMOVAL.json`. No installed linter or
installed compiler was replaced by this work.

## What was retained

76 missing source modules and 563 supporting files were moved into the main
tree. Rules, fixtures, regression scripts, configuration, documentation and
audit history are retained, not just executables. Three otherwise omitted
initializer and macro probes were moved into their canonical fixture folders.

111 shared source files were compared against their earlier common state:
43 were identical, 39 had main-tree-only changes, seven had incoming-only
changes, and 22 required reconciliation. Main-tree changes from concurrent
workers were preserved. The 124 divergent support-file alternatives are
retained for recovery; they were not blindly copied over current tests.

`audit-migration-preimages.zip` is the single compact recovery archive. It is
5,440,285 bytes and contains 1,420 files, including all 187 source files from
the qualified `.138` snapshot. It also retains divergent incoming files,
original main-tree preimages, historical maintenance scripts and small
qualification receipts. Old executables, SDK copies and large generated
models are deliberately not archived.

The preservation check accounts for all 1,037 remaining authored files on
the retired tree's maintained surfaces, by exact SHA-256 matches to canonical
files or archive entries. `AUDIT-TREE-MIGRATION-PRESERVATION.json` records the
original relative paths and recovery locations. The archive's file-by-file
hashes are in `AUDIT-TREE-MIGRATION-ARCHIVE.json`. Generated compiler outputs
and redundant old build snapshots are not maintained source inputs.

## Reconciliation decisions

- Main dispatch, configuration and catalog registration contain the union of
  incoming policies and current main-tree work. The installed executable
  remains unchanged. The migration candidate is not a release image.
- The current pooled schema reader, native graph validation, assignment
  metadata validation, coordinate checks, keyword context and bounded row
  access were retained. Incoming consumers use those facts. Obsolete large
  fixed tables and weaker readers were not restored.
- Boolean replay, contract queries and option-base handling were reconciled
  against their shared preimages. Current compiler-bound conversion, control
  flow, conditional-result, empty-body and credential consumers were retained
  rather than replaced with older copies.
- Repeated string emptiness, trim and redeclaration findings have one active
  owner. Superseded main-tree publishers were disconnected to avoid duplicate
  findings; their original source is still recoverable. The older arithmetic
  module is retained but not registered over the newer native provider.
- Existing tests retain current main-tree controls and add the incoming
  policy suites. Missing `test_proposed_rules.ps1` helper definitions were
  recovered from the incoming script. Native link tests use the real compiler
  layout rather than forcing an incompatible library prefix.
- The historical `.115` scratch cleanup entry point is retired. Canonical
  fixture folders must not be treated as its old generated-output directory.

## Verification and limits

The Windows migration candidate built successfully, with no source changes
during that build. The compiler metadata changes also built successfully.
Linux GCC frontend compilation passed; this is not native Linux linking,
execution, packaging or CI proof. Build receipts pin the exact images and
source inputs. Concurrent main-tree edits after the candidate build are
listed separately in `AUDIT-TREE-MIGRATION-LIVE-DRIFT.json` and are not claimed
as tested by that frozen image.

The original 67-suite integration run and subsequent targeted runs are
retained, including failures. The latest per-suite result and unresolved
failures are summarized in `AUDIT-TREE-MIGRATION-ASSESSMENT.json`. Failed
checks do not become passes merely because source migration is complete.
Combined release qualification remains incomplete and the installed linter
is not promoted. Remaining failures include compatibility controls,
unevaluated-expression filtering, procedure-body discrimination and current
producer/consumer provenance or refusal expectations. Their logs are kept
under `migration-test-logs` for the next focused repair batch.

The installed linter's static source review covered 346 files with zero
errors and 426 warnings. A final changed-file review is recorded separately
in `AUDIT-TREE-MIGRATION-FINAL-LINT.json`: 13 files, zero errors and 61
warnings. Mutable-state, complexity and
standalone-include advice is not interpreted as new compiler defects. Static
lint is not substituted for the native semantic regression results.

The two FBC metadata fixes preserve the wire layout and generated-program
behavior. OFFSET storage atoms no longer expose their executable child as
an assignment metadata child. Generated includes retain a noneditable macro
invocation anchor without inventing a replacement-token physical range.
See `AUDIT-MIGRATION-FBC-OFFSET.md` for source paths and regression scope.

## Audit count

The historical `.138` reviews were transferred, preserving all four
concurrently changed heap-review rows. The consolidated 3,102-entry inventory
initially had 2,127 not applicable, 270 mapped, 294 partial and 411 deferred
entries, with 705 open. A subsequent scope correction reopened Pylint `C0104`
as partial. At the migration checkpoint there were **706 open**, with 269
mapped and 295 partial entries. Subsequent policy completions are recorded in
`UPSTREAM-RULE-AUDIT.md` and `audit-progress.json`; this historical transfer
count is not the current backlog. This migration restores already-recorded
reviews into the main ledger and closes no new upstream target. It does not
assert that the combined candidate has passed release qualification.

## Removal safety

Removal is restricted to the exact retired root. The three `bin`, `inc` and
`lib` junctions point to `C:\FreeBASIC` and are unlinked nonrecursively before
removing ordinary retired-tree contents. SDK directories and selected SDK
file hashes are checked before and after removal. No current main-tree
source, installed binary, compiler object tree or unrelated scratch tree is
part of that deletion. Authored recovery bytes remain in the small archive;
obsolete generated output is discarded and can be regenerated as needed.

<!-- end of AUDIT-TREE-MIGRATION.md -->
