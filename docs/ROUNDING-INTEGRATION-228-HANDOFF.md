# Complete rounding integration, ruleset .228

Project: fb-linter / fbc semantic integration
File: ROUNDING-INTEGRATION-228-HANDOFF.md
Purpose: Record completed NUM-041 integration and the current installed pair.
Responsibilities: Tool identities, affected evidence, inventory closure and limits.
This file intentionally does not claim whole-audit or performance completion.

The integration phase is complete as of 2026-10-15. The source freeze is closed.
The integration owner retains the common-contract and combined-release role;
no new upstream target is reserved. The completed NUM-041 reservation is released.

| Artifact | SHA-256 |
| --- | --- |
| Installed `C:\fblint\fb_linter.exe` and fixed integration candidate | AC92A1D1316032F290CE1887810293566F08677526C2D96A440112D52F09AE31 |
| Unchanged `fbc\bin\fbc-semantic.exe` | 17C0FE049C35EC18764F7A5BB3E40C33D3E763A90F686DCD79E088A00492BE4C |
| Fixed `C:\fblint\linter.rollback.exe` | C43428BBD0B01ADEA3CDC18FDA5BE2CB03F57CFA905BCC938C62F3763608D39A |

The accepted worker module uses verified original-float provenance for source
and transported macro payloads. Ambiguous or incomplete evidence still refuses
atomically. Native Int/Fix and exact scalar C rounding aliases retain original
literal ownership, written-whole, finite-value and result-type checks. No fix
rewrites source or removes an external call.

The captured peer image was single-threaded and rejected jobs 4 at the CLI.
The owner corrected `audit-tools/build-candidate.ps1` to pass `-mt` and record
the complete compiler arguments. The fixed candidate slot was rebuilt once
from the same frozen product sources. BUILD01 proves a qualified source read,
452 matching source pins and zero subsequent drift. Its generated C temporary
was removed. No compiler, ordinary compiler image or extra source tree was built.

Affected acceptance includes:

- 26 complete rounding cases, 21 main sites and 10 macro sites, jobs parity,
  Windows/Linux compiler facts, six encodings and atomic refusals.
- 30 legacy boundary cases and nine independent native frontends.
- Warning-free static lint on both unchanged rounding headers.
- Three controls for the independently reviewed incoming policy changes.
- Five installed smokes: version, explanation, main jobs 1/4 and macro jobs 4.
  Compiler discovery uses the unchanged adjacent pointer; explicit compiler
  overrides are absent. Main findings are identical across jobs 1/4.

The original default comparison remains a recorded exact-parity failure:
159 findings replace the previous 247. All 88 removals were reviewed against
the pre-existing peer implementation and compiler facts. The 83 legacy numeric
warnings duplicate unchanged NUM-003 findings; the five API warnings are outside
the documented generic/ordinal-name policy. Selected tests retain 83 legacy-only
findings, 83 NUM-003 findings under joint selection, and the API positive/negative
boundaries. The other 159 finding objects retain exact order. No policy was
changed to make this review pass, and the original failed receipt is preserved.

The candidate default run takes 57.199 seconds, above the historical 30-second
ceiling. This phase qualifies functional integration. It does not qualify
performance, establish a controlled speedup, exclude a timing regression, or
claim native Linux execution. The installed baseline was not repeated, the
retained model was not regenerated, and unrelated broad matrices were not run.

Current receipts:

- `ROUNDING-INTEGRATION-228-FREEZE02.json`
- `ROUNDING-INTEGRATION-228-MT-BUILD01.json`
- `ROUNDING-INTEGRATION-228-MT-FOCUSED01.json`
- `migration-test-logs/ROUNDING-INTEGRATION-228-MT-BOUNDARY01.log`
- `ROUNDING-INTEGRATION-228-MT-DEFAULT01.json` (original parity failure)
- `ROUNDING-INTEGRATION-228-POLICY-DELTA01.json` (reviewed functional acceptance)
- `ROUNDING-INTEGRATION-228-QUALIFICATION.json`
- `ROUNDING-INTEGRATION-228-INSTALL.json`
- `ROUNDING-INTEGRATION-228-INVENTORY01.json`

The CSV and durable generator both map Clippy `unused_rounding` to FBL-NUM-041.
Three fresh/stale reducer controls pass without fetching catalogs or executing
the full generator. This closes one row: 3,102 total entries now contain 2,127
not applicable, 350 mapped, 352 deferred and 273 partial, leaving 625 open.
The overall requested upstream-rule implementation goal is not complete.

<!-- end of ROUNDING-INTEGRATION-228-HANDOFF.md -->
