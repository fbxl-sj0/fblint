# ISC004 original array-element handoff

Project: fb-linter upstream audit
File: UPSTREAM-INITIALIZER-LITERALS-HANDOFF.md
Purpose: Describe the private completion of Ruff ISC004 for combined adoption.
Responsibilities: Native policy, minimal compiler facts, integration seams and proof.
This file intentionally does not authorize installation or inventory credit.

## Native policy

Retain `FBL-STR-018`, category `str`, warning severity and its existing default
activation. An original array element containing unparenthesized adjacent
string literals receives one warning, even when the element joins more than
two parts. Actual original EX parentheses exempt an intentional join. The
warning asks the developer to review a missing separator or group the intended
value. There is no automatic change to element count or literal bytes.

The original Ruff checker and fixtures are pinned in
`build/initializer-literal-work/original-checkers.json`, Git blobs
`5ab78a133d01e395371a3e5de11f9738cf9757d0` and
`974667544a973a0f5c145e30f8386c70648511d7`. Their direct collection-element
and actual-parentheses distinction is retained for native FreeBASIC arrays.
Python collection spelling and the upstream unsafe automatic fix are not
invented for FreeBASIC.

Compiler-owned initializer roles distinguish global/local/fixed/field arrays,
inferred bounds, nested dimensions and implicit constructor inputs from scalar
members of record-array elements. Named constants, intrinsics, explicit
constructor calls, explicit operators and ordinary noninitializer expressions
stay quiet. Original source/macro identity determines locations. Multiple
generated warnings at one visible macro invocation use normal publication
coalescing. No brace, variable-name or cooked-value recognition is used.

The existing QB parser rejects declaration array-initializer syntax. That
measured grammar boundary is recorded rather than counted as a linter failure
or silently claimed as supported. Ordinary QB array-element assignments remain
quiet. FB, deprecated and fblite initializers, including Option Escape where
supported, are covered.

## Minimal producer extension

Private compiler `fbc-initializer-closure.exe` is
`09ECBC2565E9544FCAE3D37CE87D7032921C723F4CB55FFC10474A5D1417B045`.
Capability127, `array-initializer-input-closure`, adds:

```text
H expression E symbol TARGET array-initializer-target RANK
K symbol GLOBAL_NAMESPACE original-array-initializer-count COUNT
```

Existing original array-input K triples remain unchanged. Each original input
has an independent target/rank edge and contributes to one module count. Reset
occurs at BeginModule; the count is exported only for a committed full model.
Reduced models advertise unavailable and emit neither new payload. The count
key deliberately avoids the native reader's existing expression-property
`array-initializer-` prefix.

The frozen parent also exposed a real capability125 observation defect: member
lookup during constructor/declaration setup can have a live header statement
but no active original source expression. The measured failing state was
expression0, statement688, active-line0. Preserve prefix bookkeeping, then skip
this non-expression member observation when statement identity is absent or
the active source-expression line is less than1. Do not weaken identity/type
checks for real parsed receivers. The incremental patch includes a bounded
identity diagnostic and tests both actual old receiver consumers.

`initializer-compiler/initializer-input-closure.patch` changes only
`tooling/semantic-expressions.bas` and `tooling/semantic-model.bas`, using two
small includes. Exactly two replacement units are built; three previously
qualified private objects are borrowed and180 shared objects reused read-only.
There is no AST/symbol/header layout, parser, RTL, gfxlib or sfxlib change.

Merge only these incremental changes. The frozen experimental parent contains
placeholder capabilities120-123; do not replace the integration owner's real
peer implementations with those placeholders. Preserve all actual peer facts
through126. Adapt the two private absolute includes to canonical include paths.

## Consumer integration

Private module `fb_linter_initializer_literal_inputs.bi` is
`3ED16CE55A62592D086210903F504ECA4A9B0F2FAEB079A8EE061609FA4129A1`.
Candidate `fb_linter_initializer_literal_candidate.exe` is
`F8B136625182478DB942A9969F9848FC021CFB365779274FA6279E570B899BCC`.

Adopt the module after the frozen literal-adjacency and implicit-origin
helpers, replacing its private include with the canonical relative include.
The reused implicit module supplies origin coverage; including it does not
dispatch STYLE-007/008. Add
`FblintRunContextRule(RunInitializerLiteralChecks, FilePath)` and retain full
contract/constant inputs whenever STR-018 is enabled. Update its explanation;
there is no new catalogue ID.

Inside legacy `RunStringLiteralRuleChecks`, after its existing shared options
call, disable only `CheckInitializer` and return if no other branches remain.
Preserve `StringLiteralRuleOptions`, STYLE-007/008/009 activation and explicit
preference. The previous implicit-literal packet independently disables only
the two implicit style branches. Compose those changes instead of restoring
one legacy branch while adopting the other. Mechanical private staging is in
`qualify-initializer-literals.py`.

The consumer validates every required module capability, independent target
edge, count, original group, token/lexeme and physical/macro origin before
publishing anything. It does not Ungroup away the policy's explicit-parenthesis
exemption. Same-identity lowered snapshots are followed only through actual,
bounded decreasing-ID provenance. Missing or contradictory facts, reduced
models and stale source refuse atomically.

## Qualification and owner boundary

`INITIALIZER-LITERALS-READY01.json` is the final acceptance index. It pins the
accepted consumer build, producer build and focused controls, all authored
sources and two retained full model/diagnostic pairs. The main fixture has11
exact sites across Linux, Win32 and Win64. The runtime fixture has four exact
sites and six executed assertions covering cardinality, intentional grouping,
numeric-escape bytes and initialized field arrays.

All 72 final focused controls pass, with 38 independently read native full
models and 17 expected atomic refusals. All seven authored/overlay FreeBASIC
files, 25 generated boundary/runtime sources and three generated contract
sources lint with zero errors, warnings or information findings. The final
freeze rechecks 964 pins, including 480 canonical consumer build inputs, with
zero source drift. The authoritative inventory remains 590 open: 314 deferred
and 276 partial. This private completion receives zero closure credit until
the owner accepts the combined, installed pair.

The runtime object and model are generated by the private compiler, explicitly
selecting the fixture as main with `-c -m`. The installed standalone SDK links
that object using its existing Windows library layout. This does not compile
the source a second time or change either SDK layout. Earlier boundary receipts
retain grammar-fixture and link-harness failures; only the final successful
receipts listed in READY receive acceptance credit.

Producer qualification verifies exact full/off/stock generated bytes in three
target/backend contexts, reduced payload absence, two-module counts26/0,
original grouped inputs, constructor roles and both prior receiver/literal
consumers. Boundary controls cover macros, includes/remapping, five BOM source
encodings, wide literals, actual two-root jobs1/4 finding-object equality,
suppression, unchanged fix bytes and neighboring public/private rules.

No shared build source, catalogue, generator, inventory or installed executable
was changed. No unrelated broad sweep or native Unix execution is claimed.
Scratch C/ASM, objects and runtime executables are removed with their bounded
temporary directories; only two compiler replacement objects and one fixed
compiler/consumer image slot remain. No compiler tree or executable archive was
copied. The integration owner must qualify the actual combined and installed
pair before granting the exact ISC004 inventory/generator credit.

<!-- end of UPSTREAM-INITIALIZER-LITERALS-HANDOFF.md -->
