<!--
Project: fb-linter composed semantic qualification
File: INTEGRATION-278-BOOL-LOOPS.md
Purpose: Identify qualified Boolean, loop and widening work awaiting source/public adoption.
Responsibilities: Behavior, exact artifacts, scoped proof and remaining ownership gates.
This file intentionally does NOT claim installed coverage or completion of the upstream backlog.
-->

# Qualified composition, ruleset 2026.10.278

The optimized private pair completes the reviewed native scope of four pending
upstream entries: misplaced widening, Boolean literals, floating loop conditions
and immutable loop conditions. Canonical source adoption and public promotion
remain pending. An adoption attempt returned without mutation when it found a
new string-repeat qualification using the shared prerequisite compiler.

The existing lint/analyzer/combined products still share one core. This batch
adds one explicit lint diagnostic, FBL-BOOL-041. The registry has 360 providers,
808 diagnostic IDs and the unchanged 92 analyzer IDs. Thirty reviewed diagnostic
IDs now declare their accepted-model requirement independently of ownership.
Explicit `--no-semantic` retains its existing source-only contract.

## Behavior

- FBL-NUM-030 stays in the shared numeric policy pass. It handles built-in
  arithmetic, Shl and Not, safe operand bounds, intermediate casts, actual bit
  fields, macros, native/fixed widths and 128-bit destination type domains.
  FreeBASIC's masked constant shift counts are respected.
  `check-implicit-widening-casts` defaults to false. There is no rewrite.
- FBL-BOOL-041 identifies original integer literals in compiler-selected Boolean
  destinations, including constants, selected arguments, returns and conditions.
  Named constants, computed values, floating literals and unary minus remain
  distinct. `bool-literals-ignore-macros` defaults to true. Advice preserves
  selected overloads and FreeBASIC True = -1; there is no rewrite.
- FBL-LOOP-016 follows actual selected floating tests in WHILE and DO predicates,
  including direct truth tests, comparisons and evaluated short-circuit arms.
  Integer conversions, unevaluated queries and floating call arguments do not
  establish a returned floating predicate. Macro, continued, included and mapped
  forms use compiler-owned locations.
- FBL-LOOP-017 shares the existing loop/storage-effect machinery. It recognizes
  stable local scalar inputs, including ByVal copies, comparisons, read-only
  body uses, explicit exits and repeated loops. Writes, mutable aliases, shared
  storage, opaque code and unsupported dependencies remain quiet. This is an
  advisory about unchanged inputs, not a claim of nontermination or callee purity.

## Exact artifacts and source closure

Optimized linter: `candidate-optimized/fb_linter.exe`

SHA-256: `F89BB929672CB858F1B4E745771C16E8F341A58746CB27B23CF5A037423025B9`

Semantic compiler: `producer/fbc-semantic.exe`

SHA-256: `FABBDF8AB09FEEF4A9EA4C92EFD9E11EDA2B7E2CEC2A1FB431850C9A176131D6`

The consumer build pins 653 inputs. Its first-active-include audit confirms that
all private replacements are active. A byte-identical schema parent was needed
to keep canonical include guards from preempting the private reader changes.
The superseded image was retired with its hash and failure evidence retained.

The compiler rebuilds four observer objects and reuses 185 qualified objects.
The parent link was reproduced first and compared after normalizing PE timestamp
and checksum fields. No runtime library was rebuilt. Stable-v1 remains the
semantic product default; the ordinary compiler's native default is unchanged.

## Qualification

`optimized-controls/progress.json` records 17 passing phases for the exact pair:

- 114 unique handoff/reader controls, counting each prerequisite receipt once.
- 108 numeric controls, including all 30 reviewed missing-compiler selections.
- Twelve maintained widening cases and 22 maintained loop cases.
- Product-engine and diagnostic-dispatch suites.

The compiler separately passes twelve ordinary backend emission comparisons:
win32 and win64 code and diagnostics match the parent with capture off, text
capture and binary capture. Twelve paired CONST rejection cases, comprising
24 compiler invocations, retain the guarded signed/unsigned 128-bit failure.
Twelve sealed/composed comparisons independently confirm the intended broader
immutable-condition scope on win32, win64 and Linux.

The updated loop fixtures change comments only. Their executable statements are
identical. They now describe both diagnostics at shared sites and stable
read-only uses that the old Boolean-only subset omitted. Suppression controls
use real source comments: the native lexer discards the tail after a continuation
underscore. The old floating-neighbor oracle's narrower immutable expectations
are retained as a superseded scope check; the reviewed neighbor and maintained
loop regressions pass.

Installed source-only strict review has no errors or warnings across the changed
implementation/compiler files and the additional reviewed regression sources.
The older unrelated numeric-policy oracle still fails equally on the .276
parent and composed candidate; exact parity is retained. This is not a claim
that all legacy tests, all platforms or the entire upstream audit pass.

## Pending adoption

`source-adoption-plan.json` identifies the bounded canonical changes and retained
preimages. `acceptance-spec.json` is a draft for four entries; it cannot be
accepted before public installation and installed controls succeed. The source
adoption controller rechecks worker ownership, canonical baselines and public
hashes. It never replaces executables or the compiler pointer.

Public commands remain .273 with their original compiler and pointer. The
ledger remains 130 complete and 456 open out of the original 586 entries. No
coverage credit is taken by this private qualification.

<!-- end of INTEGRATION-278-BOOL-LOOPS.md -->
