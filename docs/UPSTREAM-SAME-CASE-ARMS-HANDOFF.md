# Repeated SELECT bodies: FBL-CASE-013

Medium implementation worker, 2026-10-16. Dedicated integration owns shared
adoption, combined and installed qualification, promotion and inventory credit.
This packet changes no shared build input or installed tool.

The upstream is Clippy `match_same_arms`, pinned to revision
`e0c899d9997393d3e017f3e1737c4fa34fed2bde`. The original checker, UI fixture
and expected diagnostics are retained unchanged under `build/same-case-arms-work`.
`upstream-sources.json` records their exact URLs and SHA-256 identities. The
checker compares normalized bodies and guards, then respects intervening
overlapping patterns when deciding whether arms can be grouped. Its suggested
merges require review. FreeBASIC has ordered CASE expressions, ranges and CASE
ELSE rather than Rust pattern bindings and guards.

## Native predicate

The policy is an explicit-only warning in category `case`. It reports each
later CASE body equivalent to an earlier body in the same accepted SELECT,
provided their alternatives can be grouped without crossing an unproved
comparison or two-sided overlap barrier. Adjacent bodies preserve label order.
For separated bodies, exact selected constant matching domains establish that
at least one label can move past every intervening clause. Unknown CASE
operands can execute work and prevent this proof. CASE ELSE can absorb an
earlier body only when intervening matching sets do not capture its inputs.
No source rewrite is performed.

The accepted SELECT input and lowering inventories establish clause identity,
ordinal, original selector, comparisons, ranges and fallback. Existing native
matching-domain helpers preserve integer widths, signed conversion, floating
unordered behavior, string termination and target wide-character behavior.
Unclassified comparison domains remain unknown. The two work counters used by
these synchronous helper calls are saved and restored; unrelated CASE caches
are neither needed nor changed.

Body boundaries come from executed pre-load SCOPEBEGIN/SCOPEEND identities.
The CASE header owns its comparisons and following scope opening. The next CASE
header owns the preceding scope closing and cleanup. Physical line ranges or
an assignment-only scan would lose those cleanup operations. The policy retains
every root inside the exact completed native scope, including nested structured
flow, jump tables, object construction and destruction, calls and explicit
control transfers.

Normalization retains native class, type/subtype, selected operation and options,
every class-specific K payload, canonical H symbol relation, argument modes and
defaults, jump-table values/targets, constants, offsets and child order. Source
occurrence IDs do not become operands. Parsed statement opening tokens and
completion roles retain written control structure. Different macro definitions
and expansion ancestry remain distinct even when their output folds alike.
The same macro definition remains eligible when its accepted body also agrees.

Source automatic locals must have corresponding declaration slots, names,
types, attributes and native scopes. Compiler-origin SELECT caches and checking
temporaries use unique native declaration or occurrence slots rather than
unstable generated names. Distinct temporaries never collapse just because
their types agree. Persistent locals retain canonical identity and remain
distinct. Global bindings, fields, procedures and outer control targets also
retain canonical identity.

An internal label can be normalized only when its definition and every retained
use stay inside the arm. Native branch edges, jump tables, H symbol relations
and explicit ASM symbol tokens all participate. An assembler reference outside
an arm preserves that label's external entry identity. Arbitrary assembly in
a candidate body and unsupported native shapes provide no equivalence proof.
There is no instruction-text interpretation or identifier-spelling inference.

## Debug checking contracts

Instrumented models contain compiler BOUNDCHK/PTRCHK nodes with a selected RTL
call. Line numbers and filenames differ between otherwise identical written
operations. The policy verifies the parent checking-node class, runtime origin,
RTL status, exact alias, function shape, return type, every formal mode/type and
selected argument identity before treating verified line/file literals as
diagnostic context. Checked values, bounds, dimensions, descriptors and other
arguments remain in the body comparison.

The supported contracts are `fb_ArrayBoundChkEx`, `fb_ArraySngBoundChkEx`,
`fb_ArrayDimensionChk` and `fb_NullPtrChk`. Generated line literals can retain
the formal's top-level Const qualifier. Filename operands must be literal
addresses; an arbitrary expression cannot be hidden as diagnostic context.
An ordinary source/foreign call using a checking helper's name or alias gets
no exemption. The exact registration, AST builder and ASM token exporter
sources are retained as text and pinned by `checking-contract-sources.json`.
No compiler, reader or RTL source was modified or rebuilt.

## Owned implementation and adoption

The product files are:

* `build/same-case-arms-work/fb_linter_same_case_arms.bi`
* `build/same-case-arms-work/fb_linter_same_case_inputs.bi`
* `build/same-case-arms-work/fb_linter_same_case_check_inputs.bi`

`build_same_case_candidate.py` records private main/catalogue/contract hooks and
all consumed build input hashes. Include the consumer after the existing CASE,
storage, site and expression helpers; dispatch `RunSameCaseArmsChecks` through
the context-rule wrapper. Register and describe `FBL-CASE-013`. Retain semantic
contracts and native CASE numeric/type inputs when it is explicitly selected;
the private constants copy contains that separate required retention hook.

Generated main, catalogue, semantic dispatcher, contracts and constants copies
are harness material. The builder also takes a stable private snapshot of the
concurrently maintained object-initialization rule. Its
`PrivateDependencySnapshot` records the exact consumed bytes. None of these
private shared-file snapshots should replace newer integration inputs wholesale.
Adopt the three authored modules and explicit hooks into the current combined
source instead.

Canonical B73 already supplies the required facts, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
Scratch preflight and retained body keys use a 256-MiB budget; work is capped at64 million units,
individual normalized keys at512 KiB, intervals and findings at100,000 each,
and recursive/native scope walks have explicit depth limits. Hash buckets index
candidate bodies; unrelated SELECT groups do not require all-pairs comparisons.
Every root stages advice and verifies fresh physical sources before publication.
Missing, reduced or contradictory required facts fail with no partial findings.

## Focused acceptance

`SAME-CASE-ARMS-READY01.json` is the final packet receipt. It pins the fixed native
image, three product modules, five controllers, three fixtures, original Rust
sources, compiler reference sources, three retained real model/diagnostic pairs,
SDK/producer and helper identities. Failed development receipts and diagnostic
probes are not final acceptance evidence.

The final controller receipts are `SAME-CASE-ARMS-NATIVE05.json`,
`SAME-CASE-ARMS-CONTRACTS03.json` and `SAME-CASE-ARMS-EDGES04.json`. They cover
nine main sites and eight boundary sites across Win32/Win64/Linux, binary/text,
jobs1/4, live generation, macros, includes, physical remaps, renamed identifiers,
suppression, disabled semantics and nonwriting fix mode. Instrumentation tests
exercise all four checking helpers, with actual array/dimension/pointer
operands retained in the comparison.

Boundary controls distinguish blocked ranges/fallbacks, dynamic CASE effects,
separate static locals, different local references, terminated string content,
macro definitions, foreign checking calls, opaque bodies and externally observed
labels. Positive controls include nested IF/FOR/SELECT, local objects and cleanup,
EXIT SELECT, common fallback, shared macro bodies and module-level SELECT.
Contract controls cover required capabilities, scope/phase closure, clause and
operation payloads, RTL identity/signature, missing ASM symbol tokens and a
reduced bindings model.

The runtime fixture asserts CASE evaluation order, independent persistent arm
state and exact branch-local destructor effects, then prints
`SAME_CASE_ARMS_RUNTIME_PASS`. Its fixed protocol marker has one documented
line-specific FBL012 suppression. Six authored FreeBASIC files must pass strict
source lint with zero errors, warnings or info. Source-only lint remains separate
from semantic acceptance. The ready receipt supplies the final control count
and hashes. Accepted inputs freeze after it passes; integration must qualify
the combined tool before promotion or inventory credit. No unrelated broad
tests or installed closures are claimed here.

<!-- end of UPSTREAM-SAME-CASE-ARMS-HANDOFF.md -->
