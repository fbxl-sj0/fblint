<!-- Project: fb-linter upstream audit
File: UPSTREAM-PROPERTY-RESULT-HANDOFF.md
Purpose: Hand off compiler-owned missing property getter result advice.
Responsibilities: Original predicate, native presence facts and qualification.
This file intentionally does NOT install tools or change inventory dispositions.
-->

# Property getters without result-producing syntax, 2026-10-15

Ready for dedicated-owner combined qualification: Ruff `RUF066`,
`property-without-return`, proposed explicit-only warning `FBL-RET-012`,
category `ret`. Six qualified authored inputs under
`C:\fblint\build\property-result-work` are frozen. Current inventory stays590
open; this private acceptance closes no row.

## Original predicate and native mapping

The [original checker](https://raw.githubusercontent.com/astral-sh/ruff/main/crates/ruff_linter/src/rules/ruff/rules/property_without_return.rs)
is a presence check, not definite-return analysis. It excludes abstract,
protocol, overload and stub methods, then looks for any return, yield or raise
in a property body, without counting returns inside nested function definitions.
It does not require every reachable path to return and supplies no fix-it.
The inventory's older all-result-path rationale was therefore too broad.

`RunPropertyResultChecks` selects actual compiler-confirmed property getter
definitions. Setters, ordinary functions and body-free prototypes are outside
this rule. Complete original result-input closure recognizes Return and native
result-variable assignments, including qualified getter-name assignments and
ByRef Property assignments. Results produced by another called function do
not count as a result of the getter itself. A setter call through This.Value
also does not become a getter result assignment.

One source result anywhere in the getter keeps it quiet, including a result
inside a conditional arm. This deliberately does not replace RET-002 or prove
definite return coverage. FreeBASIC has no language yield form; a bare getter
Return is rejected by the compiler because it needs a value. There is no
Python-style empty-return case to approximate from text.

Empty/comment-only definitions are treated as unimplemented stubs, matching
the original stub exclusion. Assembly bodies and NAKED result ABIs are not
assumed to lack a result. Explicit END and ERROR intent is recognized only
through accepted runtime calls plus their compiler keyword identities and
actual getter ownership. An ordinary block closer, implicit generated call
or procedure merely named Error does not establish that intent. Presence of
an ERROR operation is not a claim about unhandled exceptions or all paths.

The consumer indexes source headers, result-write closure, body owners, parsed
statements, actual block closers, runtime termination operations and macro
sites in bounded passes. It does not count lowered nodes as source statements
or search source/comment text for Return. Header opening-token LOC or validated
macro origins provide exact sites. Source fingerprints are checked before
atomic staged publication. Missing facts refuse the context before findings.

Existing B73 supplies every fact. No compiler edit, new sidecar capability or
compiler rebuild was needed. Existing RET-001 remains unchanged and continues
to select ordinary function definitions rather than pretending it covers these
property definitions. No new CLI/configuration option is needed.

## Final focused qualification

All43 focused controls pass against11 independently read full native models:

- PROPERTY-RESULT-QA03.json:28 controls and nine models. Three exact baseline
  sites distinguish side-effect-only getters, EXIT PROPERTY without a result,
  and a getter calling a returning helper. Direct/assigned/conditional/zero/
  ByRef results, empty stubs, END, ERROR and assembly bodies remain quiet.
  Linux32/64, Windows32/64, Darwin, FreeBSD, text/binary, jobs1/4, live models,
  renamed owners/members, physical #line, UTF-16, suppression, fix and dry-run
  pass. Property definitions are accepted in fb mode only: deprecated, fblite
  and qb rejection are three separate compiler controls, not accepted models.
  A fourth compiler control proves bare getter Return fails with error9.
- PROPERTY-RESULT-EDGES01.json:12 controls and two models, with two exact
  sites for a setter-only side effect and an expanded missing-result getter.
  Qualified getter-name and ByRef result assignments, paired setters, abstract
  prototypes, explicit ERROR after another statement, and a comment containing
  Return remain correctly classified. Actual ret selection/ignore, default
  opt-in, jobs1/4, live honored/unhonored suppression and included/remapped
  macro sites pass. Default-mode output may contain other existing rules;
  the gate separately proves RET-012 is absent rather than suppressing them.
- PROPERTY-RESULT-RUNTIME02.json:three controls, including one real native
  build/run with four assertions. Qualified result assignment returns42;
  a ByRef result aliases the live field; getter/setter access observes writes;
  and a retained reference updates the later getter value. No incomplete,
  error-raising or terminating getter is called. The generated runtime source
  passes strict source-only lint with no findings.
- Eight damaged contexts refuse atomically: missing result capability,
  per-body count, original result write, original header, body closure, source
  locations, macro origins or procedure-typing capability. Healthy encoded
  wire rewrites precede mutations. The broad location/origin controls remove
  the complete relevant record families, not an optional single route.

The final A9F107DE image has an actual warning-clean O0/-exx/-mt build, one
emitted C file and zero frontend/later drift. All56 qualified input pins and
480 compiled canonical source inputs recheck without drift. Strict source-only
lint is clean for the consumer, two fixtures and generated runtime source.
Fixture compilation intentionally retains compiler warning13 for getters that
do not explicitly set a result; no other native warning is silently removed.

Earlier attempts remain visible and are not final acceptance. PROBE01 proved
bare Return invalid; PROBE02 accepted the corrected initial fixture. QA01 hit
a GCC16.2 internal compiler error during waccess in the unchanged existing
DECLARATIONNAMEAPPEND routine, after a zero-drift frontend boundary. A bounded
repeat with the same authored BASIC inputs, flags and toolchain succeeded
without a GCC workaround or semantic source change. Different scratch paths
mean the emitted C files are not claimed byte-identical. No reproducible cause
for that backend failure is established. QA02 subsequently exposed only the
incorrect deprecated-dialect test expectation; QA03 uses explicit negative
dialect controls on the same final image. RUNTIME01 used unsupported empty
parentheses on a non-indexed property access; RUNTIME02 corrects that harness
syntax and proves the actual native behavior.

All temporary source/model/C/ASM/object/runtime artifacts were removed
automatically. The authored folder contains only small source/controller files;
the two probe scripts are investigations, not qualified handoff inputs. One
fixed private linter slot is retained, with no archive chain. Public BD09C9B7
and B73 images remain unchanged. No unrelated broad suite, whole-source
semantic lint, capacity gate, native Unix execution or installed acceptance
is claimed.

## Dedicated integration action

PROPERTY-RESULT-READY01.json pins this packet. Keep the active combined
qualification stable. When intake is available:

1. Adopt fb_linter_property_result.bi after fb_linter_result_rules.bi, where
   the procedure/result, assignment-site and native phase helpers are available.
   Dispatch RunPropertyResultChecks after RunSemanticResultChecks.
2. Add sorted FBL-RET-012 catalogue/count and the explicit-only, non-fixing
   explanation from the staged controller. Preserve the peer RET-011 entry
   and use ret consistently for reporting and selection.
3. Retain contract/constant facts in SemanticContractRulesEnabled and
   SemanticConstantRulesEnabled for SelectedRuleCount >0 and
   RuleIsEnabled("FBL-RET-012", "ret"). Adopt narrow hooks, not staged whole
   main/catalogue/reader replacements.
4. Run the unchanged core and edge controllers against the combined
   --image/--compiler pair with fresh receipts and no --build. The runtime
   controller separately uses the installed native build compiler and proves
   language/runtime behavior; it is not a third consumer-image gate.
5. After combined and installed acceptance, map exactly Ruff RUF066 and add
   its durable late generator override. Replace the old all-paths rationale
   with this presence predicate; do not credit definite-return analysis.

Dedicated integration owns registration, promotion and inventory adoption.
Earlier packets remain frozen, including BOOL-038's category note. The
MmapWriteExec prerequisite remains parked and incomplete. No new target is
reserved by this handoff.

<!-- end of UPSTREAM-PROPERTY-RESULT-HANDOFF.md -->
