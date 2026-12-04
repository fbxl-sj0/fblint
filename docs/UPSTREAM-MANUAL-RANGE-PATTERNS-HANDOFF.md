# Compiler-selected manual range patterns: integration handoff

Clippy manual_range_patterns is implemented privately through existing lint
FBL-CASE-011. The former matcher only counted distinct AS CONST singleton
slots. The accepted baseline finds one of eight authored probe sites; the new
consumer finds all eight and fourteen boundary sites on Win32, Win64 and Linux.
The official inventory row stays partial until dedicated integration accepts
and installs the combined tool. No inventory credit or global completion is
claimed. The medium-worker reservation is released with this READY packet.

Apply manual-range-adoption.patch. It changes only fb_linter_case_rules.bi and
adds fb_linter_case_ranges.bi. Main, catalogue, dispatch, public IDs and reviewed
engine ownership stay unchanged. Captured check/application, current shared
source application and registry validation all pass. The source graph was
frozen from 647 shared inputs; the new include brings the private graph to648.
No compiler, reader, runtime, shared source or installed image was changed.
The accepted semantic producer already supplies every required observation.
Integration owns source-version/cache handling and combined acceptance.

The official checker, UI test, expected diagnostics and both licences are
retained under upstream at Clippy revision aa80f9e2cf8e01661a1b679f65d3831b05b58c16 with exact
URLs and hashes in upstream-sources.json. The upstream threshold is three
alternatives, or two when at least one is a range. Its union permits order
changes, duplicates, overlaps and very large ranges. This implementation uses
a bounded merge sort over selected closed intervals rather than enumerating
values or parsing numeric spellings. Named constants and compiler-folded
expressions are supported as an additional FreeBASIC convenience.

For ordinary SELECT, independent input/comparison records supply the actual
selector and selected operand types, values, relation and branch disposition.
Existing exact integer coverage handles comparison promotion, signedness and
small storage. AS CONST uses actual converted table bounds. Each interval is
normalized to a fixed 128-bit order before merging; signed minima, full-width
unsigned maxima and crossing zero require no host signed overflow. Empty or
unproved alternatives never become guessed literal values. Calls, mutable
inputs, overloaded/unclassified comparisons and relational CASE IS clauses
remain outside this pattern policy. Floating, Boolean and string selectors do
not acquire an integer interval merely because their source labels look like
consecutive numbers. A BASIC string range also accepts longer intervening
strings, unlike Rust scalar char/byte patterns; actual integral code units can
use the normal integer path.

128-bit builtin conversions, groups, immutable atoms and proved builtin
add/subtract, bitwise and bounded shift operations retain two unsigned words.
Signed arithmetic overflow and unsupported runtime calculations stay unknown.
The compiler can materialize an implicit 128-bit conversion through an
address-backed Win32 temporary without retaining an expression predecessor.
The independently paired original integer endpoint plus the selected scalar
comparison type proves that conversion. No temporary name, nearby expression,
source spelling or inferred purity contract is substituted for this evidence.
Wide comparisons on narrow selectors clip in the same mathematical order,
including mixed signed/unsigned behavior. The older general CASE coverage
helper now refuses wide IDs before indexing its fixed 64-bit type tables.

The private physical-site adapter uses the accepted CASE opening-token LOC,
SRC and FILE records and bounded outward macro provenance. It preserves
physical #LINE and included-file attribution. Missing required sites reject the
staged root instead of publishing a subset. Only FBL-CASE-011 uses this adapter;
neighboring CASE diagnostics retain their existing reporting behavior. The
finding suggests an inclusive To range in the selector's type and offers no
automatic rewrite. Review retains selected conversions and control effects.

Qualified consumer: 6B9E7880DD650BB700B65FF80A77D6B77CFFF7E224E0B2B4A21A9C32D5B48719.
Reused producer: A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B.
Two-file source delta: D1A76BDD395E1DED7A4655F5739185D0FF261605398B6B2B00274F283EAC5E47.

All29 focused controls and four adoption checks pass: the private build,
accepted baseline-gap evidence, six exact target cases, ten public CLI checks,
seven atomic missing/duplicate/unavailable/site/stale refusals, two unchanged
neighbor fixtures, strict source lint and a directly executed native program.
The 22 authored sites agree across all three semantic targets. Live compiler,
text/binary models, jobs1/4, analyzer ownership, disabled semantics,
suppression, non-writing fix, physical include and #LINE mapping are covered.
The neighboring duplicate/overlap/empty-range oracle is unchanged. All five
affected BASIC files lint at0/0/0; the native fixture narrowly documents its
single required result print. It executes all256 byte values, mixed-width
comparisons and signed/unsigned 128-bit endpoints against typed range forms,
returning MANUAL_RANGE_RUNTIME_PASS with exit0. The accepted runtime and
explicit SDK CRT paths are pinned; no runtime was rebuilt. Deliberate negative
to unsigned boundary conversions retain the compiler's warnings in the receipt.
No native Linux execution or unrelated broad suite was run.

MANUAL-RANGE-READY01.json pins the private consumer graph, source preimage,
controllers, upstream references and evidence. Regenerable C/ASM and damaged
models are removed after terminal qualification, and one consumer image is
retained. Dedicated integration owns adoption, combined build/install
acceptance and the official inventory rationale. Peer reservations and every
earlier sealed READY packet are preserved. The global migration remains open.

<!-- end of UPSTREAM-MANUAL-RANGE-PATTERNS-HANDOFF.md -->
