# Single-comparison SELECT: medium-worker handoff

Proposed explicit-only warning `FBL-CASE-014`, Clippy `single_match` and
`single_match_else`. Owned packet: `C:\fblint\build\single-select-work`.
Freeze only after `SINGLE-SELECT-READY02.json` succeeds. Dedicated integration
owns shared adoption, combined/installed qualification, promotion and inventory
credit. Earlier packets remain frozen.

## Original policy and FreeBASIC behavior

The exact checker and nine UI input/fixed/expected files are retained from
Rust Clippy revision `3bab72760884584f001c58f05cfe63c27db5158b`. URLs and
SHA-256 values are in `upstream-sources.json`. The original policy considers
one interesting pattern plus a fallback, excludes multiple-pattern alternatives
and macro-produced selectors/patterns, preserves commented empty fallbacks,
and skips a nonempty ELSE containing only one statement. Rust destructuring,
irrefutable bindings and exhaustiveness are not FreeBASIC CASE semantics.

The native counterpart reviews an ordinary SELECT containing exactly one CASE
with one value or IS comparison and an optional CASE ELSE. An implicit fallback
or an uncommented empty ELSE corresponds to `single_match`; a fallback with
at least two direct source statements corresponds to `single_match_else`.
Empty primary arms, multiple clauses/labels, ranges and one-statement fallbacks
stay quiet. AS CONST explicitly requests lookup lowering and remains outside
this readability policy.

Only compiler-selected builtin comparisons with a constant original CASE value
qualify. A dynamic CASE expression can change the selector after SELECT captured
it, so it is not treated as a constant Rust pattern. Exact target domains cover
ordinary integers, Boolean, nominal enums and floating values. Selector storage
must preserve the numeric domain. Exact pointer storage plus an integer constant
supports ordinary pointer predicates, including null checks. Builtin narrow/wide
string lvalues and static literals are supported; computed managed string
results, UDT conversion routes and unclassified comparisons remain unknown.

Header-native temporary UDT objects also keep the construct quiet. A scalar
field can hide such a receiver: SELECT captures its value before the CASE
comparison, while IF can compare before flushing expression temporaries. User
cleanup may observe that ordering. A pointer temporary does not own a UDT's
lifetime. This is a conservative advice boundary, not a claim that ordinary
temporary receivers always change behavior.

Native branch targets identify EXIT SELECT. Every intervening SELECT in a
qualified multi-level exit is preserved. EXIT FOR can remain inside a proposed
conditional; an exit targeting an inner SELECT does not block advice on an
outer one. Assembly, GOSUB and legacy error resumption make their entire owner
opaque, including control written outside the SELECT. Other procedures in the
same module remain eligible. Stable original token identities preserve the
guard after OPTION NOKEYWORD.

The message asks users to consider IF while preserving selector evaluation,
arm scopes and comments. No automatic rewrite is offered.

## Compiler facts and adoption

Existing schema27 B73 facts suffice. No compiler or reader addition is needed.
The pinned producer is `bin/fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
Seven focused parser, construct, lexer and symbol references are retained with
local source paths and hashes in `compiler-references.json`.

Product modules:

- `fb_linter_single_select.bi`: selected comparisons, exact types, original
  origins, bounded source ordering and publication.
- `fb_linter_single_select_inputs.bi`: complete clause/body indexing, source
  ownership, native pre-load exit targets and scope/temporary barriers.

Include the runner after `fb_linter_assertions.bi`, add
`FblintRunContextRule(RunSingleSelectChecks, FilePath)`, register the ID in
category `case`, and request complete semantic contracts on explicit selection.
The private builder records the exact hooks and explanation text. No numeric
constant-retention hook is needed. Do not copy private main, catalogue,
dispatcher, contracts or object initializer snapshots over newer shared files.

Complete SELECT/lowering inventories establish original selectors, stored
symbols, ordered clauses, alternatives and comparison routes. Direct source
statement ownership counts written body items rather than native cleanup calls:
a CASE header can own destruction of the preceding arm. Nested constructs count
as one source statement. Native labels, branch targets, phase membership and
source block ancestry establish exit barriers without parsing control text.

After the compiler proves an ELSE body empty, verified bytes between its known
header and END SELECT are used only to preserve lexical intent. Any comment,
continuation, directive or unexpected text keeps the fallback quiet. This byte
check supplies no types, clause structure, control flow or body semantics.
Macro-produced predicates/selectors and generated headers remain conservative;
physical include, remapped and colon-separated constructs are supported.

Required capability/group/ownership/location/target damage refuses atomically.
A valid unclassified selected comparison keeps only that group quiet. Work is
bounded at64million steps, scratch preflight at256MiB, ancestry depth at128 and
findings at100,000. Per-root arrays are released on return. Pending capacity and
iterative merge storage are budgeted. Source digests are verified before
publication; normal suppressions apply and fix mode preserves source bytes.

## Focused evidence

- `SINGLE-SELECT-NATIVE02.json`: ten native controls. Five independently marked
  main sites agree across Win64/Win32/Linux, Win64 text/binary and requested
  jobs1/4. Checked input, include ownership, physical remapping, live acquisition
  and empty units pass.
- `SINGLE-SELECT-EDGES03.json`: eighteen controls. Twelve boundary sites agree
  on three targets. Boolean/enums, relations, pointer checks, stable field/wide
  strings, body scopes, empty/commented/small fallbacks, nested/qualified exits,
  temporary receivers, macro boundaries and inline constructs are covered.
  Renamed identities, suppression/unsuppression, nonwriting fix mode, disabled
  semantics, FBLite/deprecated input and two-root jobs1/4 parity pass. Separate
  owner controls verify legacy keyword removal and opacity isolation. SDK and
  B73-generated checked programs prove one selector evaluation, actual pointer
  predicates, branch-local constructor/destructor parity and ordinary temporary
  cleanup. The first temporary probe incorrectly expected different counts;
  its corrected equality expectation records measured behavior and does not
  claim arbitrary user cleanup can cross a comparison safely.
- `SINGLE-SELECT-CONTRACTS01.json`: twenty-one healthy/damaged/reduced controls,
  including six capabilities, complete input/clause/alternative/comparison/end
  records, explicit exit target, selector/CASE ownership, physical header,
  selected route/type damage and conservative unclassified-group behavior.
- `SINGLE-SELECT-READY02.json`: three retained actual model/diagnostic pairs
  with exact source-ordered findings and strict nonsemantic lint of two product
  modules and three fixtures:0 errors,2 warnings,0 info. The only warnings are
  FBL012 advisories on the two literal runtime acceptance messages. They are
  test-protocol output rather than debug logging and are retained deliberately.
  The controller verifies those exact two source sites and refuses any other
  finding. READY01 preserves the initial zero-warning-expectation failure.
  Total focused controls53.

The READY pin set records the exact private native image and is the acceptance
boundary. Earlier failed receipts are exploratory evidence and are superseded
by the final controls. No native Linux/Win32 execution, whole-tree semantic
lint, combined qualification, installed acceptance, promotion or inventory
closure is claimed. Both upstream rows retain their documented FreeBASIC
adaptation boundary until dedicated integration adopts and assesses them.

<!-- end of UPSTREAM-SINGLE-SELECT-HANDOFF.md -->
