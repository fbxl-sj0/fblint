# Return-copy semantic completion: integration handoff

Existing selected lint FBL-RET-010 now implements the FreeBASIC return-copy
policy corresponding to Ruff RET504 and Clippy let_and_return. This private
packet is ready for dedicated integration. Both original inventory rows remain
partial until owner acceptance; no inventory credit or installation is claimed.
The global goal stays open.

Original implementations, fixtures and licenses are pinned in upstream-sources.json:
Ruff `e3304857ec138fa90dac0a6ca07c05940b2db90b` and Clippy
`4e2a51faef383650d36a282d0b04b86c83e9d773`. Ruff matches a direct local
assignment immediately before returning that binding, with global/nonlocal and
captured-scope exceptions. Clippy matches an inferred last local binding and
its tail value, with language-specific annotation, macro and borrow conditions.
The BASIC provider covers the applicable union through actual Return statements
and accepted value assignments/initializers. BASIC requires many explicit types;
the advice retains their conversions rather than erasing annotations or making
an unsafe automated edit. There is no implicit Rust tail-value syntax here.

Physical lines, comments, ASCII spelling and source adjacency no longer decide
matches. Compiler ST parents, lexical blocks and IF-arm identities establish
adjacent sibling statements. Blank/comment lines, continuations, colon statements,
initializers and source macro pairs are supported. Nested arms remain distinct;
labels, intervening work and scope cleanup boundaries interrupt the pair. Earlier
ordinary reads no longer suppress the final redundant copy. An unrelated ByRef
parameter or argument does not make this local escape.

Canonical bound storage identifies the same local at assignment and Return.
Scalars, dynamic/fixed strings, enum values, pointers and trivial records are
covered. The message explicitly preserves the local's conversions and storage
semantics, including narrowing and fixed-width string initialization. Actual
source address exposure and selected reference arguments block their slots;
computed argument temporaries expose their own value, and compiler-owned runtime
borrows are distinct from source escapes. STRPTR's explicit address receipt
keeps an exposed string quiet. Complex address places remain opaque instead of
inventing pointee aliases. Shared/static/reference/parameter storage, arrays and
multi-target initializers stay excluded. UDT constructors, copy/assignment/
destruction behavior and RTTI are checked before recommending that a record copy
be removed: a constructor may expose its destination slot before the last copy.
Opaque
assembly and legacy nonlocal exits stop the proof. No alias analysis or complete
interprocedural effect model is claimed, and no rewrite is offered.

Demonstrated compiler gap: inferred enum and record copies and fixed-string
declaration initialization lacked original assignment receipts. Three private
compiler units extend existing accepted initializer observations to those value
domains. Constructor paths, field-list initialization, arrays and reference
declarations do not acquire an invented builtin copy. The new full-model
capability is value-initializer-copies; older/reduced producers refuse this rule
instead of silently omitting those cases. No schema extension or reader patch
was needed. The unchanged native reader accepts the stable-ABI packets and the
unchanged independent Python reader accepts both native-ABI fixture packets.

Qualified identities:

- Consumer BUILD04: `7084F93D13C8DF6B5A63C1CA611A5ACE009849693DE5F1646742CD4BE031652E`.
- Producer: `B723810328D93B7B7D24919CA9B2EF7B146585ADD33209C0E5892E63386CA137`.
- Consumer adoption: `C8510546DE69393FD2D146D56C06D1551538042F0D9518B06977AA88F377FCDA`.
- Compiler observer patch: `933C30485E35AB5CB374C4F6A3F218DA4723E53F1163E881416F9DC1E131EECF`.

Apply the compiler patch to fbc and the consumer patch to fblint, then qualify
and promote the combined pair under dedicated integration ownership. The compiler
patch filename retains its original narrow name, but its final contents include
fixed-string observations and value-initializer-copies. Its capability is after
variable-cleanup inputs, so the earlier Boolean and widening capability insertions
compose; bounded preimage checks demonstrate that composition. Both patches also
pass current nonmutating applicability checks. No shared source is replaced by
the private snapshot.

All 52 focused controls pass. Eight native controls cover Win64/Win32/Linux,
GAS64 and binary packets. The main oracle has sixteen exact sites and the shape
oracle five, including both single-line and compound IF arms. All
21 healthy/capability/missing-receipt/location/reduced/stale
controls pass; damaged inputs refuse atomically. Two independent reader controls
accept the new ordinary assignment observations. All 12
CLI/explanation, engine/profile, no-fallback, include/suppression, physical remap,
no-fix, actual two-root jobs1/4 and UTF8-BOM controls pass. The Unicode fixture
uses a narrow String declaration for its suffix because FBC Unicode literals
have a wide character type. Ordered worker findings agree. Seven affected BASIC
files pass installed strict source lint0/0/0. Lint, registry and adoption count
once each in the total. Registry, dispatch, provider count359, public IDs807,
selected-only ownership and version are unchanged.

The baseline relink matches installed producerA3F40241 after PE metadata
normalization. Only three compiler translation units were rebuilt, reusing the
accepted .269 object graph; no runtime library was rebuilt. All six final
producer controls preserve generated C, diagnostics and console output exactly
against that baseline across two fixtures and three targets. This is bounded
producer evidence, not whole-compiler, cross-target runtime or installed-pair
qualification. BUILD01-03, PRODUCER01 and the first producer qualification are
superseded prototypes, not final acceptance. Initial protocol fixture errors
are not credited; final receipts pin the corrected language-consistent fixture.

Dedicated integration owns application, combined acceptance, installation and
official inventory credit. Shared implementation inputs, installed images,
peer reservations and earlier READY packets were not modified by this worker.
No unrelated broad suite was repeated. Exact source pins and a bounded artifact
manifest are retained in RETURN-COPY-READY01.json.

<!-- end of UPSTREAM-RETURN-COPY-COMPLETION-HANDOFF.md -->
