# Clippy regex_creation_in_loops: FBL-STR-035

The medium worker's private packet is `build/regex-in-loops-work`.
`REGEX-IN-LOOPS-READY01.json` seals the candidate, focused acceptance and
ten-path adoption patch. Dedicated integration owns composition, registry
regeneration, official upstream disposition, combined acceptance and install.
Shared source and installed executables were not modified.

The existing inventory marks `regex_creation_in_loops` inapplicable because
FreeBASIC has no standard regex constructor. Selected external TRE/PCRE calls
now establish a concrete applicable equivalent. This packet implements that
equivalent as explicit lint rule `FBL-STR-035`. It reports a constant regex
compilation request on a reachable control-flow cycle within a source loop.
It offers an ownership review, with no automatic code movement or fix.

The original Clippy checker and UI tests are pinned at
`aa80f9e2cf8e01661a1b679f65d3831b05b58c16`. The sealed invalid-regex packet
already retains those exact files and licences; `upstream-sources.json`
references and hashes them in place. Its original matcher requires a selected
regex constructor, literal or constant string, lexical loop and MIR cycle.
The new checker preserves those distinctions for native FreeBASIC APIs.

The prerequisite is `build/invalid-regex-work/INVALID-REGEX-READY01.json`,
SHA256 `BDEF16C52E79FD4F267ED40234AC85FDFC6CA21C8745FED8721C91D4B2A68AA9`.
The new candidate freezes its 651 BASIC/JSON inputs, adding one module.
It reuses the prerequisite's exact selected API/signature, integer argument
and immutable literal-storage helpers. Flags and PCRE2 lengths must be
constant; custom tables or contexts are refused. Explicit lengths cannot
exceed proved storage. Zero-terminated APIs require a complete zero unit
inside that storage. Compiler-proved offsets, native widths and endianness
remain authoritative. Mutable strings, ambiguous `regcomp` providers, source
bodies, wrong signatures and indirect calls cannot establish a finding.

The checker supports the same twelve concrete aliases as its prerequisite,
including the 8/16/32-bit PCRE families and target-width TRE wide calls. It
does not validate or execute patterns. Unlike syntax validation, this cycle
check does not require target and validator wchar_t widths to match: it only
needs the compiler-proved constant request in the target's native storage.

The accepted native graph supplies exact statement and block ownership,
procedure entries, resolved labels and successors. The checker incorporates
known non-returning source bodies, then searches from the call block's
successors for a path back to that block. Starting at the block itself would
incorrectly accept a zero-edge path. Results are cached per native block;
walks use explicit bounded queues and the existing per-root work allowance.
Unreachable calls, non-emitted snapshots, opaque phases and standalone Goto
cycles outside a lexical loop are refused. For/While/Do bodies and repeated
header predicates are supported. A For-bound construction executed before
iteration is quiet. An inner loop's Exit does not hide repetition by an outer
loop, while Exit, Return, resolved Goto or a known non-returning call that
prevents all re-entry leaves the compilation quiet.

The first candidate missed IIf and short-circuit calls because the ordinary
control-flow index conservatively treats their internal branches as opaque.
The final candidate uses the existing `PointerFlowConditionalBlocks` adapter,
which proves that each such branch targets its enclosing conditional's own
false label. No shared helper is changed. A root containing a known
non-returning call is excluded from conditional cycle findings: another arm
could repeat even though the regex arm stops before or after compilation.
This is a conservative refusal, not a claim of branch-sensitive value flow.
Static object initialization does not move its constructor's regex call into
the surrounding loop's procedure. FreeBASIC does not allow a direct dynamic
function call as a scalar Static initializer, so that invalid syntax is not
used as a language-equivalence test.

The new module is
`candidate/src/fb_linter_regex_in_loops.bi`, SHA256
`8A82FDCCE3A633835A0851058173875F0FD5DB71DC8F230C6461C2E8D63B871B`.
The final multithreaded unoptimized consumer is
`974A565167F5E1D87F51548A429859BC5ADC990BD4D1841FDCF4ACC36FC8DE3D`.
It built with all warnings enabled and no compiler output. The producer is
the sealed while-float coordinate image
`BAFF2EF2264AE6E6B74C63CB426F62ED7BCD5AF429F7720C04EA9BD6677B7CE2`.
Existing schema 27 facts suffice; there is no compiler or reader delta.

`regex-in-loops-adoption.patch`, SHA256
`357CE9FFBDC31FBDC35D422C3329F12A3A9432ABF0FABBCD2F749AEDDDEB78FE`,
applies above the sealed invalid-regex prerequisite. It adds the module and
private rule registration, dispatch and existing semantic-input gates.
The raw-regex module changes only by adding this module's include after the
invalid-regex include. Generated registry deltas are review material;
integration should regenerate them against its combined graph. This packet
introduces no new native archive or runtime dependency beyond the prerequisite.
The candidate inherits its eight regex DLL imports and qualified UCRT64 PATH;
the prerequisite handoff describes the required build and runtime packaging.

All 45 focused controls and four adoption checks pass. Twenty marked API/loop
sites agree across Win64, Win32 and Linux. Six source-expression, macro and
discarded-result sites agree on Win64 and Linux, and three conditional/header
sites agree across all three targets. Negative controls include one-pass
loops, outer exits, non-returning calls, mutable patterns, dynamic inputs,
storage overrun, local bodies, wrong signatures and a once-only static object.
Fourteen semantic contract controls plus two conditional ownership controls
require atomic refusal of unavailable, damaged or stale facts. Binary export,
live compiler invocation, include and #Line attribution, suppression, jobs 1/4,
disabled semantics, analyzer exclusion and non-writing fix mode pass.
FBL-STR-034 matches its sealed candidate on both canonical API fixtures;
FBL-STR-033 matches on its positive fixture. Combined selectors preserve all
eight expected loop findings. Six new BASIC source inputs lint at 0/0/0.

No global completion or official inventory credit is claimed. Integration
should revise the incorrect inapplicable disposition with this concrete API
scope and retain the stated refusals. All own processes were terminal before
generated C, assembler and damaged semantic-model copies were removed. The
storage receipt records exact removed sizes. The packet keeps one consumer
and reuses its producer, native archive and upstream reference in place.

<!-- end of UPSTREAM-REGEX-IN-LOOPS-HANDOFF.md -->
