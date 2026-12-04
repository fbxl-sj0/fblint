<!-- Project: fb-linter native character patterns
File: UPSTREAM-CHARACTER-PATTERN-HANDOFF.md
Purpose: Transfer the qualified medium-worker character-pattern packet.
Responsibilities: Native scope, compiler observations, evidence and adoption.
This file intentionally does NOT install tools or close inventory rows.
-->

# Native character patterns

This private packet implements Clippy `manual_pattern_char_comparison` as
explicit-only informational `FBL-STR-035`. Work is under
`C:\fblint\build\character-pattern-work`. Dedicated integration owns shared
sources, combined qualification, installation and inventory decisions.
Earlier READY packets are unchanged. This packet receives no private inventory
or heuristic-migration credit.

The original [Clippy checker](https://github.com/rust-lang/rust-clippy/blob/aa80f9e2cf8e01661a1b679f65d3831b05b58c16/clippy_lints/src/string_patterns.rs),
UI source, expected diagnostics/fixes and MIT/Apache licenses are pinned in
`upstream-sources.json`. Rust's checker recognizes character-equality closure
predicates supplied to string Pattern consumers. FreeBASIC has no corresponding
closure interface. Its native analogue uses selected INSTR/INSTRREV queries and
complete single-character strip loops with native ANY patterns.

## Native behavior

Repeated positive single-character searches joined by OR/ORELSE, or absence
tests joined by AND/ANDALSO, qualify when their exact input, start, direction
and string representation agree. Normalized comparisons, reversed operands,
NOT, eager normalized Boolean operators, grouping, default/explicit equal
starts and pure matching start expressions are supported. Only the maximal
eligible expression is reported. Raw position arithmetic, mixed directions,
different inputs/starts, thresholds other than found/absent, existing ANY
queries, multi-character/empty needles and effectful operands stay quiet.

Complete pre-test DO/WHILE prefix or suffix strip loops qualify when their
only body statement is the matching builtin assignment. Prefix MID(value,2)
and its whole-remainder length forms map to LTRIM ANY; suffix
LEFT(value,LEN(value)-1) maps to RTRIM ANY. Condition, body, block and exact
storage ownership must agree. Wrong steps/receivers, indexed/pointer targets,
extra statements and post-test loops stay quiet. Fixed STRING*N targets are
excluded: repeated padded assignments demonstrably differ from one trim.

Byte strings, target WSTRING code units and USTRING UTF8 scalars remain
distinct. Constants are measured in the selected units. CHR of a safe local
integral value, fixed STRING*1 locals and UCHR of a safe UBYTE value can be
single-character patterns. Unknown/reference/escaped/shared values stay quiet.
Wide zero terminators, malformed/multiple-unit patterns and unproved scalar
conversions stay quiet. U+FFFD and invalid UCHR scalars are excluded for USTRING:
an actual malformed buffer proves that substring and ANY repair behavior can
differ. Constructor recipes retain target-sensitive identity before folded
producer-host payloads are considered.

Advice requires an exact physical expression or loop opening location.
Includes and #LINE remapping retain physical ownership. Expanded macro bodies
without an exact physical expression range stay quiet, while all their search
occurrences still require complete observations. No source spelling is used to
infer APIs, types, bindings, values or flow. There is no automatic rewrite.

## Compiler and reader additions

The installed producer lacks original INSTR/INSTRREV operands. The private
producer adds `original-string-search-inputs`, without changing code generation
or existing capability numbering. Parser observations capture exact original
haystack, pattern and optional start E handles before runtime coercion consumes
them. A successful selected result emits a dense occurrence, independent H
marker and per-module count, including quiet ANY queries. Omitted start means
the native INSTR default1 or INSTRREV default-1. Counter state resets per root.

Every input is checked for canonical form, ordering, source/statement/module
ownership and selected runtime identity. Counts and markers must close. A
separate selected-call scan also rejects deletion of every K/H observation with
a repaired zero count. Required capabilities and complete original comparison,
loop, assignment, declaration and storage facts are mandatory. Findings are
planned before publication; missing facts fail atomically. Work, memory, depth
and findings have explicit per-context limits.

Two existing reader validators and the Python sidecar helper accepted only
FB_STRMID. They now accept exact FB_STRMID/17, FB_WSTRMID/7 and FB_USTRMID/26
alias/result pairs. Unrelated aliases or mismatched result types are refused.

The producer uses installed 4B11C854's pinned link graph and frozen baseline
sources, with two private observation objects. The frozen primitive-type
header is a build prerequisite, not an adoption rollback. Nine later shared
compiler revisions remain preserved for integration. This packet does not
qualify that newer combined compiler.

## Evidence and adoption

`CHARACTER-READY01.json` is the final authority for current images, build pins,
receipts, source/model manifests and patch hashes. Only CHARACTER-BUILD11 and
SEARCH-COMPILER02 identify the final images. Earlier unsuccessful builds,
prototype models and failed/controller-limited checks remain historical.

The focused receipts cover:

- CHARACTER-NATIVE01: ten transport, target, include, remapping, instrumented,
  live and empty-root controls over 31 deliberate source cases.
- CHARACTER-UNICODE01: four text/binary and Win64/Win32/Linux controls over
  fourteen byte/wide/UTF8 cases.
- CHARACTER-EDGES02: 21 additional effect, storage, eager-Boolean, macro and
  explicit-length cases, with eight exact physical findings. EDGES01 had two
  reversed-comparison site expectations and an unsupported macro-site
  expectation; the implementation did not change for their correction.
- CHARACTER-CONTRACTS03: 31 healthy/erasure/capability/payload/reduced/old/stale
  controls. Accepted cases from CONTRACTS01/02 are reused only with the exact
  unchanged image/source/module pins. Those controllers stopped on a fixture
  footer insertion error and an inappropriate full-reader check of a reduced
  expressions model. Neither failure is counted as acceptance.
- CHARACTER-MID-CONTRACTS01: two alias/result mismatch refusals.
- CHARACTER-PROTOCOL01: explanation, unchanged fix mode, actual two-root
  jobs1/4 ordered parity, no heuristic fallback and documented suppression.
- SEARCH-PRODUCER02: twelve off/full/bindings code-generation comparisons and
  one actual serial two-module counter reset. SEARCH-UNICODE-PRODUCER01 adds
  three Unicode code-generation comparisons. Nonhost targets are compiler
  output evidence, not native execution claims.
- CHARACTER-RUNTIME01: two checked SDK/semantic native executions comparing
  search sense, starts, byte trimming, NUL/extended bytes and UTF8 search, plus
  actual fixed-padding and malformed-UTF8 counterexamples.
- CHARACTER-LINT01: installed strict source-only lint of all nineteen modified
  product, compiler, reader, harness and fixture files, with zero findings.
- CHARACTER-ADOPTION01: two nonmutating `git apply --check` controls.

Adopt `character-adoption.patch` in C:\fblint. It adds two focused modules, the
normal main/dispatch/explanation/catalogue/contract hooks, exact MID reader
validation and the RULES entry. Adopt `character-compiler-adoption.patch` in
fbc; it adds the original-search observer/parser hooks and the matching Python
MID validator. Both apply to the current shared source context. Private
absolute routing includes are build scaffolding and are absent from adoption.
Reconcile FBL-STR-035 and catalogue counts with any later combined packet.

Run the focused controllers against the eventual combined pair before granting
inventory credit. The current official inventory remains 385 mapped, 310
deferred, 276 partial, 2131 not applicable, 586 open of 3102; catalogue696.
Shared sources, installed images and shared build inputs were not modified.

Storage cleanup and retained hashes are recorded in CHARACTER-STORAGE01 and
CHARACTER-READY01. Only one consumer and one producer image are retained.
Owned regenerable C/ASM/objects and Python caches are removed after terminal
verification. Qualified source, minimal patches, models and receipts remain.

<!-- end of UPSTREAM-CHARACTER-PATTERN-HANDOFF.md -->
