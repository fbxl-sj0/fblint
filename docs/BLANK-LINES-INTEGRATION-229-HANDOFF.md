# Qualified E303 integration candidate, ruleset .229

Historical snapshot notice, 2026-10-15: the fixed candidate slot below has been
superseded. Its 2797... qualification applies only to that captured image.
The later combined .229 image is installed with passing smokes; E303 is
mapped. The qualified .230 snapshot awaits its promotion boundary. The earlier prefix failure was a fixture-context error, now resolved.
Read [the current integration handoff](PREPROCESSOR-NUMERIC-INTEGRATION-HANDOFF.md)
before installing. The installed pair remains unchanged.

Project: fb-linter upstream rule integration
File: BLANK-LINES-INTEGRATION-229-HANDOFF.md
Purpose: Preserve the qualified combined candidate until safe installation.
Responsibilities: Current identities, affected acceptance and promotion boundary.
This file intentionally does not claim installation or an inventory closure.

The combined source is qualified. Installation and installed smokes remain
pending because peer jobs were using the installed executable. The source
freeze is released. Preserve their processes and the current working image.

| Artifact | SHA-256 |
| --- | --- |
| Fixed integration candidate, `.229` | 2797B8E1DD46CADD837883E8B5F28894FF4E3604037B31424401BE339BD06751 |
| Installed `C:\fblint\fb_linter.exe`, `.228` | AC92A1D1316032F290CE1887810293566F08677526C2D96A440112D52F09AE31 |
| Unchanged semantic compiler | 17C0FE049C35EC18764F7A5BB3E40C33D3E763A90F686DCD79E088A00492BE4C |

The owner included the worker's physical blank-line module, dispatched it
after delimiter spacing, removed the obsolete file-wide aggregate and counters,
and added the public explanation for existing FBL010. It reports each excessive
run at the following physical line: two blanks before an unindented line, one
before an indented line. The policy uses presentation indentation; it does not
infer compiler block ownership. Block-comment content, unfinished continuations
and trailing EOF runs retain their documented separate treatment. No fix is
provided. No compiler semantic extension was required.

`BLANK-LINES-INTEGRATION-229-BUILD01.json` records exit zero, a qualified
multithreaded source read and 453 matching source pins, with zero drift. The
worker corrected its fixture and controller while the backend was running;
those two files do not affect the compiled source. FREEZE02 captures their
accepted revisions. No second build was needed, and generated C was removed.

The actual combined candidate passes:

- All 52 current worker cases, including accepted native Windows/Linux-target
  fixture facts, six encodings across three line endings, malformed-input
  refusal, suppression and exact jobs 1/4 parity.
- Seven owner profile/fix/EOF controls. Strict default leaves FBL010 disabled;
  style default reports five physical sites. Fix and dry-run preserve scratch
  bytes and plan no repairs. Joint selection retains the prior FMT-002 EOF
  finding without an FBL010 duplicate. The public explanation is available.
- Static lint with no main/module warnings. The current fixture retains one
  intentional FBL001 warning on a whitespace-only test line.

The supplemental harness initially used unsupported `--dry-run`; its failure
log is retained. The corrected test uses documented `--fix-dry-run` and reuses
the three already completed passing controls. No product code changed for that
test correction. No dense timing replay, unrelated broad matrix, new compiler
build, automatic source rewrite or native Linux execution is claimed. The
previously recorded timing limitation remains unqualified.

Current evidence:

- `BLANK-LINES-INTEGRATION-229-FREEZE02.json`
- `BLANK-LINES-INTEGRATION-229-BUILD01.json`
- `BLANK-LINES-INTEGRATION-229-FOCUSED01.json`
- `BLANK-LINES-INTEGRATION-229-POLICY02.json`
- `BLANK-LINES-INTEGRATION-229-QUALIFICATION.json`

At the promotion check, PIDs 22520 and 11864 were using the installed image.
These are observations, not persistent process identities. Recheck exact image
paths and pinned inputs before guarded promotion; never cancel a peer job or
overwrite an active image. After promotion, run installed version, explanation,
profile, worker-parity and compiler-discovery smokes before closing Ruff E303
in both the CSV and durable generator. No closure is claimed yet: 625 remain
open, and the overall upstream-rule implementation goal is unfinished.

<!-- end of BLANK-LINES-INTEGRATION-229-HANDOFF.md -->
