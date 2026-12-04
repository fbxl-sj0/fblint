<!--
Project: fb-linter upstream coverage
File: INTEGRATION-263-FFI-POLICIES.md
Purpose: Record native C-call policies, uncovered forms and qualification.
Responsibilities: Exact ownership, source proof, runtime effects and installed limits.
This file intentionally does NOT claim complete pointer/string coverage or Clang speed parity.
-->

# Native FFI policies, 2026.10.263

The optimized .263 core is installed in all three public products. The compiler,
its discovery pointer and runtime libraries are unchanged. Four counterparts
close and two receive partial coverage. The accepted ledger is 111 complete and
475 open; the full goal remains active.

| Upstream entry | Native rule | Reviewed disposition |
| --- | --- | --- |
| bugprone-bitwise-pointer-cast | FBL-PTR-045 | Partial: direct pointer slots and an exact complete copy |
| bugprone-not-null-terminated-result | FBL-STR-027 | Partial: proved fixed buffers and original length expressions |
| bugprone-swapped-arguments | FBL-API-040 | Native built-in and user-defined conversion pairs |
| bugprone-signal-handler, cert-sig30-c, cert-msc54-cpp | FBL-SEC-030 | Native C callback and reachable-call policy |

All four are explicit lint policies with warning severity. They reuse compiler
identities and the shared analysis core. The signal policy walks selected call
topology to enforce an API contract; it does not introduce symbolic execution
or path-state propagation. The analyzer product gains no new diagnostic IDs.
No check offers an automatic source rewrite.

## Native predicates and remaining coverage

Pointer representation advice requires selected external C `memcpy`, original
depth-two arguments, direct source pointer slots, consistent native address/type
receipts and one complete target-width copy. Fields and parameters are covered.
Ordinary pointer arguments and integer storage remain quiet. The broader upstream
pointer-to-pointer predicate also admits alias expressions, dynamic/partial sizes
and deeper pointer slots; those relevant forms remain open. FreeBASIC has no
`std::bit_cast`, but that does not justify closing the transferable C-memory part.

Terminator advice follows selected C memory/string APIs, original `strlen` or
`wcslen` expressions and proved fixed storage. A typed pointer cast can change a
buffer's view without changing its verified storage; integer round trips and
arithmetic do not prove a buffer. Copy/move/transform counts exclude the terminator,
zero searches stop before it, and comparisons can include an unwanted terminator.
The native fixture has fourteen exact narrow/wide sites. Pointer destinations,
heap capacities, arbitrary length variables and the scalar `wchar_t` contract for
`wmemchr` remain open. No allocation-capacity or string-lifetime proof is implied.

Swapped-argument advice compares adjacent original arguments with their selected
formal types. Both built-in and user-defined conversion pairs must fit the
opposite slots. Explicit casts and pairs from one numeric family stay quiet.
An omitted optional input or variadic tail is not a guessed argument. THIS is
stored separately from the common explicit formal chain and is checked by exact
selected identity. The old private proposal used API-032; that ID now belongs to
the installed CFNumber rule. The adopted provider uses API-040. No CFNumber
registration, predicate or diagnostic ID is replaced.

## Signal handlers and native runtime work

An exact imported `signal` registration supplies the direct callback identity.
The callback's declared C-int ABI comes from NT, not T's ABI-slot length: a Long
parameter can occupy an eight-byte slot on a 64-bit target while remaining a
four-byte C int. The minimal and POSIX safe sets use exact imported aliases.
The larger set is enabled only on supported POSIX target families.
`--signal-handler-safe-set <minimal|POSIX>` and the matching configuration key
default to POSIX; effective settings retain the normalized value.

The graph includes physical/macro direct calls, unresolved indirect/virtual calls
and compiler-selected runtime operations owned by source statements. Unknown
external calls and runtime operations are not assumed safe. Callback variables
are not resolved to guessed registrations. C++ language-version and C++-only
construct rules are not invented for FreeBASIC.

Native lowering matters even for simple source. The original fixture's fixed
ZString initializer calls `fb_StrAssign`; the inspected runtime implementation
takes `FB_STRLOCK` before choosing a destination kind. Dynamic String initialization,
printing and implicit cleanup likewise appear as native operations in the new
fixture. Unknown runtime work is grouped at its owning source statement. Compiler
CLEAR's direct C memset reuses the existing raw-memory contract and the configured
target safe set. This is conservative advice about unestablished async safety;
the tests do not deliver signals or execute the foreign functions.

Procedures are marked when enqueued, so repeated edges cannot consume duplicate
queue slots. Registered handlers share one visited set and queue for the accepted
root. Shared and cyclic bodies are visited once. Findings are heap-sorted by
source identity before atomic publication, independently of registration order.

## Input and integration repairs

The original optimized candidate passed fourteen prepared packet gates, then
failed three actual stale-source controls. PTR-045, STR-027 and SEC-030 published
findings after a controlled model's FILE hash was changed. API-040 already
refused. `production-contracts-baseline.json` preserves all sixteen outcomes.
The failed core images were retired with exact guards, reclaiming 29,004,315 bytes.

All four providers now call one shared source-input helper before analysis. It
reuses bounded byte/hash verification, requires the accepted source inventory,
and retains no cached freshness result. The duplicate late API-040 source read
was removed. Changed capabilities, original arguments and source fingerprints
must refuse without findings through the real compiler/model-loading CLI.

The installed .262 adjacent-parameter policy also failed on a variadic definition:
its untyped tail has no body variable. The maintained baseline reproduces that
error. The policy now validates the collected signature and excludes the variadic
interface before requiring body-use relations, matching its definition policy.

Two never-run live site oracles were corrected using physical source tokens.
The terminator oracle used zero-based columns and pointed to the space before
each callee. Pointer-copy now reports the callee begin, matching the upstream
checker, rather than the first address argument. Frozen predicate files are
unchanged. Replay adapters record the exact column corrections and the API ID
remap; finding predicates and quiet controls are retained.

## Maintained verification

Evidence lives under `build/backlog-20261021/stage18-ffi-policies`.
The new maintained suite has eight policy/target modes over six BASIC files,
with 49 expected finding instances at 38 distinct authored sites. Expectations
come from source tokens and retained original predicate sites, not diagnostic
output. Macro calls, shared/cyclic graphs, indirect/virtual targets and native
runtime initialization/cleanup have explicit source annotations.

The new suite and the preceding procedure/storage suite share one site/ownership
harness. Independent comparison retains all twenty old modes, 130 instances and
114 distinct sites. Configuration discovery adds the safe-set option for twelve
cases. A focused --case selector avoids replaying unrelated development cases.

The candidate has 616 compiled source inputs, 793 IDs (704 lint /89 analyzer) and
345 providers (293 lint /48 analyzer /four shared). There are 232 registered suites.
Final optimized controls and installed verification pass with the scope below. The compiler, discovery pointer
and runtime libraries are unchanged. Older numeric intended-site expectation
debt remains outside this batch. No whole-suite or Clang speed claim is made.

Primary references: [pointer representations](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/bitwise-pointer-cast.html),
[terminator lengths](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/not-null-terminated-result.html),
[swapped arguments](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/swapped-arguments.html),
and [signal handlers](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/signal-handler.html).

## Equivalent-branch scheduling repair

The maintained native-adoption suite exposed an existing default-check failure
on the 150-line vfork fixture. Both installed .262 and the first corrected .263
core exhausted the branch key traversal budget. Its model has fifteen IF arms
and no possible equal-length comparison pair. The provider nevertheless tried
to serialize every arm, including arms it could never compare.

The provider now validates the complete arm membership first, groups potential
partners by construct and statement count, then builds keys only for arms with
a possible partner. With no partners it returns before indexing native roots.
The equivalence predicate, comparison boundaries and resource limits are unchanged.
Five native reader controls cover unpaired arms, unequal lengths, a small equal
pair, an eligible oversized pair and the original vfork input. The eligible large
pair still refuses at the existing limit. The original 89-case matrix passes;
its reader uses the repaired scheduling while its historical CLI portion used
the preceding core. All 24 original CLI controls plus the new native regression
were separately replayed on the final optimized core. Section banners added
after the reader run are proved removable byte for byte; function bodies match.

## Installed acceptance

Seven selected maintained suites pass: call arguments, parameter modes, product
CLI, analysis architecture, native adoption, procedure/storage policies and FFI
policies. Twenty-eight public-product checks exercise automatic compiler and
engine discovery, eight modes on all three products and retained CFNumber ID
API-032. The combined product reports 49 expected instances at 38 distinct sites;
the lint product agrees and the analyzer excludes these lint policies. Twelve
installed configuration-discovery controls pass.

The isolated compiler has no adjacent installed include tree. The native suite
initially stopped at a missing crt/stdlib.bi include after the first four suites
had passed. The suite runner now routes an explicit include root to the shared
adoption harness. Fixture hashes and oracles are unchanged. The failed receipt
is retained; native adoption and the two remaining suites were run again on the
same optimized image. release-suites-qualified.json joins those exact results
without crediting the failed native invocation or replaying unaffected suites.

Fourteen prepared packet gates and sixteen actual production model controls
pass. Strict lint is clean across sixteen changed source/fixture paths and four
byte-identical generated branch subjects. Four --fix controls preserve source
bytes with zero planned/applied edits. The shared test harness preserves all
twenty preceding modes, 130 instances and 114 distinct sites.

Six safe-set cache controls observe one compiler launch, three finding-cache
hits and two compiler-artifact hits. Same-path configuration changes and CLI
overrides invalidate findings. Query caching retains one original-call
projection, reuses it twice and reproduces the same fourteen findings when
disabled. Disabled retained-cache counters are zero; they do not count transient
uncached constructions. Two invalid settings and two promotion/restoration
scenarios pass. The release seals 25 validations and
814 input identities.

All 123 persisted dispositions pass the actual reducer's fresh, stale and current
scenarios. Inventory totals are 495 mapped, 259 partial, 216 deferred and 2132 not
applicable. Four mappings close; the pointer and terminator forms listed above
remain open. No new inapplicable judgment is awarded. This checkpoint does not
qualify all 232 registered suites. Numeric intended-site expectation debt remains
outside the selected suites. No Clang speed-parity measurement is claimed.

Installed core: `DF8A46F157AE447D74C30896C3AAE554C3E190AC5057DD96384D2EF7E64A19B7`.
Unchanged semantic compiler: `2C3751F75967CD5856583AD011AE80FAA2EBE3E9EA839A91B5FBC0889D5D97CC`.
One .262 core rollback is retained for this promotion. Superseded owned candidate
images and the temporary native reader were retired; small preimages and their
receipts remain. `installation.json`, `installed-controls.json`,
`inventory-acceptance.json` and `final-audit.json` record installed evidence under
`build/backlog-20261021/stage18-ffi-policies`.

<!-- end of INTEGRATION-263-FFI-POLICIES.md -->
