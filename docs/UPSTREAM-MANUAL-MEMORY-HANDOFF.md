# Manual raw-memory policy handoff

Owner acceptance, 2026-10-15: the six pinned inputs were adopted into the main
tree and qualified as installed .237, SHA-256
AA000BF904288986FF350E9B8AE1501F659AE8788E3C5FAF82447270BA82182A.
All 23 combined cases and 18 independent models pass, together with the eight
edge sites, five policy controls and both live compiler runs. Installed policy
and live controls pass. The upstream row and durable override now map to
FBL-DESIGN-014. COMBINED-237-COMPLETION01.json pins installed acceptance.
The superseded private image was retired after checking its exact handoff hash
and confirming no consumer/launching batch was active. The original private
evidence below is retained as history. The two sibling-fixture controllers now
use canonical fixtures/ paths; the main qualifier also accepts the actual
shared-source build receipt. The installed compiler remains 17C0FE.

<!-- Project: fb-linter upstream audit
File: UPSTREAM-MANUAL-MEMORY-HANDOFF.md
Purpose: Pin the completed easy-worker allocation-policy contribution.
Responsibilities: Integration hooks, native requirements, proof and limits.
This file intentionally does NOT claim combined installation or audit closure.
-->

Ready for the integration owner, 2026-10-15. Upstream target:
clang-tidy `cppcoreguidelines-no-malloc`, proposed explicit-only
`FBL-DESIGN-014`. Installed .236 remains untouched. Official inventory remains
609 open until actual combined acceptance. Union policy DESIGN-015 is separate
and remains parked for the owner's occurrence-role prerequisite.

## Stable inputs

All six authored inputs are under `C:\fblint\build\storage-policy-work`.
Move the module to `src`, the two fixtures to `fixtures`, and the three
controllers to `audit-tools` when shared-input placement is safe. The main
qualifier supports canonical placement with no `--draft`. Adjust the sibling
fixture resolution in the edge/live controllers when moving them, retaining
the same fixture bytes. Do not overwrite owner's existing
`audit-tools/qualify-manual-memory-policy.py`.

| File | SHA-256 |
| --- | --- |
| fb_linter_manual_memory_policy.bi | CFB3E50A4D65F4A22951DAAE458717A91379EB42463CBFB0F0A0AB569B5300EB |
| test_storage_policies.bas | 78D35CAD0634724564747B3E526A5EA15E769176B8E27F78059D707B24093FDA |
| test_manual_memory_edges.bas | 910393835420560A940874B7D0659E498E6631F61A16D2D5B24ADE6EBD04B015 |
| qualify-manual-memory.py | 7A7C2EE449ABD8A7261C15A0FC6523AEAC95F5282F026332AE195AC5A0CB2CDD |
| qualify-manual-memory-edges.py | BB5596C1481E4DDAD13577D6254449DD5540C2649AB2598AB5BB708E0450CD14 |
| qualify-manual-memory-live.py | D7A21B4332B9C4D3CA6711BA6EAB370E7914362F515816D5E16823D116151E84 |

Fixed private image: `C:\fblint\fb_linter_manual_memory_candidate.exe`, SHA-256
`648A5CD29CC90CCDEF3C8A99C10490882FFEFB16361CCFCC39E16332244B9096`.
This is private proof, not the installed combined tool.

## Integration hooks

1. Include `fb_linter_manual_memory_policy.bi` after
   `fb_linter_default_call_rules.bi` in `src/fb_linter.bas`.
2. Dispatch `FblintRunContextRule(RunManualMemoryPolicyChecks, FilePath)` after
   `RunDefaultArgumentCallChecks` in the native-context pass.
3. Add DESIGN-014 immediately after DESIGN-013 in the catalog, incrementing its
   count by one. Candidate catalog order is exactly 686 IDs against .236.
4. Add this summary in `RuleSummaryText`:
   `Explicit selection: review compiler-bound manual raw allocation APIs without assuming a leak or rewriting ownership.`
5. Document the explicit-only, informational, no-fix policy in RULES.md. Its
   own guard requires explicit selection; style/default profiles stay quiet.
6. Only after combined and installed proof, update the upstream row and its
   durable generator override. One accepted target would reduce open to 608.

The build path in `qualify-manual-memory.py` contains the exact tested private
hook construction, source pins and source-read-boundary checks. The owner owns
ruleset/version, shared registration, inventory and promotion.

## Facts and behavior

Uses unchanged producer `bin/fbc-semantic.exe`, SHA-256
`17C0FE049C35EC18764F7A5BB3E40C33D3E763A90F686DCD79E088A00492BE4C`.
No fbc rebuild, exporter or shared reader change was needed.

Required per-module capabilities: `procedure-linkage`, `source-call-bindings`,
`parsed-expression-origins`, `parsed-macro-expressions` and
`macro-reference-origins`, plus the existing native construct ownership gate.

Reports compiler-selected malloc/calloc/realloc/free and native
Allocate/Callocate/Reallocate/Deallocate equivalents. External C imports need
the actual external alias, linkage, matching pointer/size_t ABI and no source
body. Namespace homonyms, wrong signatures, source definitions and opaque
procedure-pointer calls do not establish a standard allocator binding.

Original E CALL facts retain function calls in folded/unevaluated expressions.
Selected N CALLs cover SUBs and discarded function results. Native B/MR
references and ST/STE ownership distinguish written standalone runtime calls
from NEW/DELETE-generated helpers. No fixture-name or source-text callee guess
is used. Macro advice anchors the physical invocation. Pending findings,
bounded work and fresh-source verification remain root-local and fail closed.

Advice asks for an owned wrapper, dynamic array or typed allocation where
appropriate, while retaining ABI, failure handling, construction/destruction
and matching release families. It makes no leak, invalid-free or lifetime
claim and offers no automatic rewrite.

## Pinned evidence

- `MANUAL-MEMORY-QA05-BUILD.json`: clean build, observed GCC source boundary,
  one pinned emitted C, zero source-read or later drift. Exact generated main
  and catalog hashes are retained. No rebuild was needed for final controls.
- `MANUAL-MEMORY-QA05.json`: 23 actual CLI cases, 18 independently accepted
  native models, 13 exact baseline sites. Includes jobs 1/4 equality, no-fix,
  no-semantic quiet, Linux/Win32/Win64/FreeBSD/DOS facts, four dialects, six
  encodings, renaming, #Line, suppression, include ownership, empty input and
  atomic unavailable-capability/corrupted-call refusals.
- `MANUAL-MEMORY-EDGES02.json`: independently accepted native Linux model and
  eight exact discarded/null/dead/macro call sites. Macro NEW/DELETE and their
  generated runtime helpers remain quiet.
- `MANUAL-MEMORY-POLICY-FINAL01.json`: five passing controls on the final image:
  exact 686-ID order, explanation, joint E225/allocation findings, style-default
  exclusion and fresh live compiler generation on balanced allocation code.
- `MANUAL-MEMORY-LIVE-FINAL01.json`: DESIGN-014 selected alone, jobs 4, no
  supplied bundle or semantic cache. Both main and edge fixtures reproduce
  all 13 and 8 sites. Each has accepted=1, unavailable/skipped/operational=0.
- Final installed .236 strict static check of all three authored BASIC inputs:
  files=3, errors=0, warnings=0, info=0.

Historical QA02/03 and EDGES01 are failures retained as evidence, not current
acceptance. QA04 lacks the discarded-result repair and is superseded by QA05.
The owner's older POLICY-PREFLIGHT02 is likewise superseded by FINAL01 for
the final image.

## Reproduction and limits

Use the existing Python at `C:\freebasic-js\toolchain\ucrt64\bin\python.exe`.
Every receipt destination must be a fresh JSON filename under `docs`.

```powershell
python build/storage-policy-work/qualify-manual-memory.py --draft --build-evidence docs/MANUAL-MEMORY-QA05-BUILD.json --linter C:/fblint/fb_linter_manual_memory_candidate.exe --receipt docs/MANUAL-MEMORY-RECHECK.json
python build/storage-policy-work/qualify-manual-memory-edges.py --linter C:/fblint/fb_linter_manual_memory_candidate.exe --receipt docs/MANUAL-MEMORY-EDGES-RECHECK.json
python audit-tools/qualify-manual-memory-policy.py --linter C:/fblint/fb_linter_manual_memory_candidate.exe --receipt docs/MANUAL-MEMORY-POLICY-RECHECK.json
python build/storage-policy-work/qualify-manual-memory-live.py --linter C:/fblint/fb_linter_manual_memory_candidate.exe --receipt docs/MANUAL-MEMORY-LIVE-RECHECK.json
```

Run only the affected combined gates after integration, not unrelated broad
tests. Subjects were parsed, not executed. Cross-target models prove compiler
facts and consumer behavior, not native runtime execution. Some negative alias
declarations are deliberately parser/ABI controls, not linker proofs. The
compiler include root is the repository `inc`, since the installed prefix
does not contain crt/stdlib.bi.

Upstream custom allocator-list configuration is not exposed by this adaptation;
the implemented policy covers its standard default functions plus FreeBASIC
native equivalents. User wrappers/custom allocator contracts require their own
identity-aware configuration if that extension is added. This limitation must
remain documented rather than silently treating arbitrary aliases as malloc.

Qualification scratch directories are removed on exit. Retain only the fixed
candidate until the owner adopts and promotes the corrected combined image.
After preserving the union probe receipt, the worker removed its generated C,
model and diagnostics, the one-use probe inspector, and the superseded E211
private image already accepted in .234. Exact image/model hashes were checked
before removal; no running E211 process existed. These disposable files are
regenerable from retained sources; 16,008,416 bytes were reclaimed in total.

<!-- end of UPSTREAM-MANUAL-MEMORY-HANDOFF.md -->
