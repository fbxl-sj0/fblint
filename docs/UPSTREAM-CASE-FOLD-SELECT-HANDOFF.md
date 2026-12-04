<!--
Project: fb-linter upstream audit
File: UPSTREAM-CASE-FOLD-SELECT-HANDOFF.md
Purpose: Transfer the native case-folded SELECT implementation for integration.
Responsibilities: Explain scope, exact evidence, adoption and remaining gates.
This file intentionally does NOT authorize installation or close inventory rows.
-->

# Case-folded SELECT equality

Status: privately qualified and frozen for combined-tool adoption, 2026-10-15.
Clippy `match_str_case_mismatch` remains deferred; no installed-tool or
inventory completion is claimed. The accepted inventory remains590 open.

The implementation is under `C:\fblint\build\case-fold-select-work`.
Proposed rule: **FBL-STR-026**, explicit-selection warning, category `string`.
The integration owner retains all common source, release and disposition work.

## Semantics

The upstream reference is [Clippy's actual match checker](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/matches/match_str_case_mismatch.rs).
The FreeBASIC implementation uses compiler-owned SELECT groups, original
selectors, CASE alternatives, native comparison routes and selected runtime
applications. It does not search source lines for `LCase`, CASE or a variable
name, and does not infer a selector's output from an arbitrary nested call.

The warning identifies a constant equality alternative containing a character
which the complete folded selector cannot produce. This includes comma
alternatives and `CASE IS =`. Ranges, ordering and inequality relations are
not equality arms and stay quiet. All matched alternatives are reported rather
than only the reference implementation's first match. Normal physical-site
deduplication still applies to macro expansions. No rewrite is offered.

The actual runtime contract determines the output restriction:

* String and WString require a proved actual mode of 1, including compiler
  constants and folded arguments. Other modes use locale functions and remain
  unknown. A source function called LCase/UCase is not a native runtime call.
* UString mode 1 uses ASCII. Proved non-1 modes use the actual Unicode17 full
  conversion output exclusions, including expansions and contextual sigma.
  An unknown UString mode still shares the two branches' ASCII restriction.
* Byte/wide folding followed by native UString normalization preserves the
  ASCII restriction. This matters for BOM-encoded source and Unicode CASE
  constants. Here normalization means UTF-8 decoding/repair, not NFC/NFKC.
  Locale-based narrow/wide conversions are not given that exemption.
  In the measured BOM fixture the compiler makes the literals WString, not
  UString: three byte-selector arms therefore become locale-dependent wide
  comparisons and correctly remain unknown. The five other findings persist.
* Values come from compiler receipts, with target WString width and termination
  respected. In particular, DOS's one-byte wide literals do not mean the same
  values as their desktop equivalents. Byte-string NUL is data; wide NUL ends
  a pattern. Invalid or ambiguous conversions remain unknown, not guessed.

The existing shared value query deliberately leaves host-flattened UTF-16
surrogate C-payloads unknown for a UTF-32 target. The edge fixture records that
boundary and separately proves the same supplementary Unicode alphabet through
unambiguous UTF-8 units. This consumer does not weaken or replace that query.

## Implementation and adoption

Adopt the two authored BASIC inputs together:

* `fb_linter_case_fold_select.bi`: root-local consumer and atomic publication.
* `fb_linter_case_fold_forbidden.bi`: generated output-exclusion intervals.

`generate-case-fold-forbidden.py` reads the actual compiler's
`src/rtlib/ustr_case_data.h`, subtracts every mapping output (and contextual
final sigma) from mapping inputs, validates every Unicode scalar against the
result, and compresses it to intervals. It uses no host Unicode library. The
source table SHA256 is recorded in the generated file. Keep the accompanying
`UNICODE-LICENSE.txt` with generated data in source and redistributable docs.

Reuse the existing `AsciiComparisonFold`, selected-call index, accepted SELECT
index and source-revision/publication helpers. The consumer must be included
after `fb_linter_ascii_comparison.bi`; dispatch `RunCaseFoldSelectChecks` beside
`RunAsciiComparisonChecks`. Add STR-026 to the canonical catalog and generator
metadata, with an explicit no-fix explanation. Preserve its explicit-selection
guard until default-policy qualification is deliberately performed.

The private controller adds STR-026 to both `SemanticContractRulesEnabled`
and `SemanticConstantRulesEnabled`, only when explicitly selected. It routes
their temporary semantic include to those staged files, instead of editing
canonical shared inputs. `stage_build()` is the exact hook reference. Adopt
these retention hooks as well as the module; a test-only dispatcher is not
an installed implementation.

No compiler source, compiler image, public linter, SDK, catalog, generator or
inventory file was changed by this worker. One fixed private linter image is
reused, and each scratch directory is removed after its controller exits.

## Evidence and remaining gate

`CASE-FOLD-HANDOFF-VERIFY01.json` accepts34 focused control executions
(33 distinct checks and one healthy-roundtrip repeat),19 independently
validated native models, eight baseline sites and13 additional edge sites.
The private actual-source O0/-exx/-mt build has zero frontend/later/current
source drift and no compiler warnings. The four authored BASIC inputs pass
installed strict source lint with zero errors, warnings and information.

Final product pins:

* consumer image: `8FB68351EDB9CD0EF8A7D79DE07AF67F1D131533B67AC6CA1FF22B0437DDE574`;
* consumer module: `640888A0F48AB30248778D16031925EA8818BBDE1260122224A8F85FF95C30F8`;
* generated table: `B5CD804582E2A89EC5253BB66F5BA974AD8C3356020A93DFF49A06A42DC43B54`;
* unchanged native producer: `B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`;
* final verification receipt: `E323107E17DFA6F4037F2AFEA5D1A221D3A8B384C18432D41EE2E6812FFDFE12`.

Evidence to reuse, rather than repeating unrelated broad tests:

* `CASE-FOLD-SELECT-QA04-BUILD.json`: final immutable image/source build pins;
* `CASE-FOLD-SELECT-QA05.json`:22 successful matrix/CLI/roundtrip cases,
  including five targets, four dialects, five BOM encodings, both transports,
  live collection, jobs1/4, suppression, rename and physical Line remapping;
* `CASE-FOLD-EDGES04.json`:13 macro, literal-unit, constructor, Unicode
  expansion, supplementary-character and binding boundary sites;
* `CASE-FOLD-POLICY03.json`: explanation, include attribution, no fix and
  stale-source atomic refusal;
* `CASE-FOLD-CONTRACTS02.json`: healthy roundtrip plus six actual selected-fact
  deletion refusals, all without findings from a refused transaction.

QA05 is intentionally still marked failed: its22 successful cases were
followed by a test-only decoded-TAB indexing error before the fact deletions.
CONTRACTS02 independently completes that tail. The final verifier requires
every earlier case to pass, verifies every product/source/image/reader pin,
and reconstructs the old controller byte-for-byte to prove that its only two
later edits fix that tail delimiter and select the actual pattern LOC instead
of an unrelated variable's LOC. It does not relabel a failed run as passed,
discard evidence or rerun the successful matrix just for a receipt flag.

Initial receipts remain as honest diagnostics: QA01 found a host integer-width
compile mismatch; QA02 found the DOS oracle mismatch; QA03/REMAINDER01 found
incorrect QB fixture spelling/annotation. REMAINDER02 prompted an incorrectly
broad Unicode-promotion diagnosis; the native BOM probe instead proved a wide
comparison and legitimate unknown locale conversion. QA04 preserves that
oracle mismatch. The final consumer additionally models the independently
audited UTF-8 normalization bridge, without extending it to locale conversion.
REMAINDER03 caught the test-only writer receiving decoded fields rather than
wire fields; QA05 first requires a healthy, independently identical roundtrip
before exercising any of the actual fact-deletion controls. CONTRACTS01 also
records the harmless deletion of an unrelated input's LOC; CONTRACTS02 targets
the selected pattern's actual range and proves its atomic refusal instead.

All private controls are terminal. Required remaining gates are canonical
combined-tool adoption/qualification, protected installed-image promotion and
installed acceptance. Only the integration owner should then mark this exact
Clippy inventory row mapped and update its durable generator override.
There is no full-source, capacity, native Linux execution or release claim.
The authored packet is109659 bytes and retains no C/ASM/object/model artifacts.

<!-- end of UPSTREAM-CASE-FOLD-SELECT-HANDOFF.md -->
