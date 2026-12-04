# FURB105 native empty-output handoff

Project: fb-linter upstream audit
File: UPSTREAM-PRINT-EMPTY-HANDOFF.md
Purpose: Complete the native redundant-empty-PRINT policy for combined adoption.
Responsibilities: Original rule scope, native behavior, minimal changes and proof.
This file intentionally does not install tools or grant inventory credit.

## Missing behavior and original reference

Retain existing `FBL-IO-019`, category `io`, warning severity and current default
activation. The inventory's old console-only rationale is stale: the existing
consumer already recognizes selected console/file/printer runtime families,
immutable literal storage, native masks and statement ownership. This packet
extends that semantic consumer, rather than replacing it with text matching.

The remaining gap was substantive. The original Ruff checker also diagnoses
empty arguments among mixed output items when the separator is empty, and
empty output with an explicit end behavior. The native implementation previously
blocked every nonempty/numeric neighbor and required a final newline. It now
reports an immutable empty text item in a native semicolon-separated PRINT,
including mixed values and a suppressed final newline. There is one diagnostic
per source statement, with normal macro-site coalescing.

Original checker Git blob `68ccca88316a869de515f1de1b4d4940d629ba44` and fixture
blob `51eae1673778cf62a012efd567b059ab7ffd252d` are pinned in
`build/print-empty-work/original-checkers.json`. This includes the exact sources,
URLs and SHA-256 values. Python `sep`, `end`, unpacked arguments and keyword
argument dictionaries are not FreeBASIC syntax. Do not pretend a native comma
is an unused Python separator: PRINT comma padding produces observable spaces
and stays quiet. Native semicolon/no-newline behavior is tested directly.

## Native policy

Existing selected runtime identities, canonical formal ownership, complete
argument chains, target ABI and literal-pool storage prove empty text. Mutable
String/ZString/WString/UString variables and arbitrary calls do not become
empty merely because a local approximation or initializer says so. Wide
literal emptiness uses the target wchar width. An escaped NUL remains a
negative control, not an empty source value.

Ordinary numeric and Unicode output neighbors retain their values, evaluations
and native formatting flags. They no longer block an independently proven
empty text item. Comma padding, SPC/TAB, PRINT USING, WRITE and unsupported mask
families remain excluded because their formatting is meaningful. A bare PRINT
has no redundant text item. Source APIs with runtime-looking aliases stay
quiet unless the compiler actually selects the runtime identity. LPRINT is
qualified only in its accepted legacy dialects, not invented in modern FB.

There is no automatic I/O rewrite. The advisory explicitly requires preserving
stream-expression evaluation, other operands and their side effects,
separators, newline suppression and narrow/wide output hooks. Removing a call
can change a custom hook, error observation, lock or interleaving boundary.
Default-file byte equivalence is not a universal I/O equivalence claim.

All recognized output calls in a statement are considered before deciding.
The existing source/origin checks still precede publication; the packet uses
the common bounded publication plan instead of the old private suppression
reset and publication-budget approximation. Missing or conflicting required
contracts refuse atomically. Identical duplicate unrelated formal metadata is
harmless, while contradictory selected stream-formal ownership is rejected.

## Minimal integration

Private module `fb_linter_empty_output_complete.bi`:
`750E87BC954DF9810C12780B91ACB3181AEC87487FB6FF4DB55D6D69F81F0194`.

Private candidate `fb_linter_print_empty_candidate.exe`:
`F5AB09D543CD5DC82DA026EDBA00CC675E5AB60F51D10DC3D413A15C6C52D0B9`.

Existing compiler `bin/fbc-semantic.exe`:
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.

Replace only canonical `fb_linter_empty_output.bi` with the qualified module,
adjusting its header/footer filenames, and update the existing rule summary.
Retain the current entry point, dispatcher, contract retention, ID and default
activation. `qualify-print-empty.py` contains the mechanical private include
replacement. There is no compiler/reader/schema/API or runtime change, no new
catalogue entry and no FBC rebuild.

Update the inventory and generator rationale only after actual combined and
installed acceptance. The useful native rule is no longer console-only or
newline-only. Python-specific separator keywords are inapplicable syntax,
not missing native features.

## Accepted evidence

`PRINT-EMPTY-READY01.json` is the final index. All 58 focused controls pass with
34 independently read native full models and 13 expected atomic refusals.
The final freeze rechecks 492 pins including 480 canonical consumer build
inputs, with zero source drift.

- QA04: 16 controls; 17 exact main sites across Linux/Win32/Win64, versus six
  established public sites. Live/bundle, text/binary, jobs4, ignored/disabled
  semantics, unchanged fix bytes and missing argument/formal/layout/ownership/
  location contracts pass.
- BOUNDARIES01: 29 controls and 26 models cover all four dialects, three legacy
  printer and three Option Escape contexts, macro/colon statements, mutable
  and effectful neighbors, source aliases, formatting/padding exclusions, wide
  output, include/remap, five BOM encodings, suppression, actual two-root jobs1/4
  finding-object equality and stale-source refusal. A native executable prints
  `PRINT_EMPTY_RUNTIME_PASS`, passes six assertions and emits byte-identical
  original/manually reduced files. Stream and value expressions each execute
  exactly once in both versions. Eight runtime sites are independently checked.
  The compiler generates the main object/model; the existing standalone SDK
  links it. Printers and custom hooks are not executed or claimed equivalent.
- CONTRACTS03: 11 controls cover healthy wire, literal offsets, statement/macro
  origins, target wchar layout, identical versus contradictory formal metadata,
  reduced modes and two genuine empty policy domains.
- READY01: two retained real full model/diagnostic pairs independently validate
  and reproduce their expected sites. All three authored FreeBASIC sources,
  28 generated boundary/runtime sources and both generated contract sources
  lint with zero errors, warnings or information findings.

One warning-clean actual consumer build, QA02-BUILD, is reused throughout.
Earlier failed receipts record fixture dialect/SPC syntax, test-only conflicting
disabled-semantics arguments, an overstrict identical-duplicate test and an
incorrect raw Y-column mutation. These are not compiler defects or accepted
controls. The small `qualify-print-final.py` launcher corrects only the invalid
test CLI combination in its own process, preserving the helper source pinned
by the simultaneous boundary batch. Its exact bytes are pinned by QA04.
No additional compiler or consumer build was needed for those harness repairs.

All accepted `build/print-empty-work` inputs are frozen. Temporary generated
C/ASM, objects, executables and byte-output files are removed with their bounded
scratch directories. Only the fixed candidate and two small retained model
pairs remain. Shared sources and installed executables are unchanged; no
unrelated broad scan or native Unix execution is claimed.

The authoritative inventory remains 590 open: 314 deferred and 276 partial.
Dedicated integration owns combined/installed acceptance and the exact FURB105
inventory/generator credit. No closure credit is claimed by this private packet.

<!-- end of UPSTREAM-PRINT-EMPTY-HANDOFF.md -->
