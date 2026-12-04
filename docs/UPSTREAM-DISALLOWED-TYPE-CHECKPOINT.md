<!-- Project: fb-linter upstream audit
File: UPSTREAM-DISALLOWED-TYPE-CHECKPOINT.md
Purpose: Preserve the configured type policy and its remaining fact dependency.
Responsibilities: Honest scope, ownership, native observer contract and next gates.
This file intentionally does NOT close the upstream target or authorize promotion.
-->

# Configured type policy checkpoint, 2026-10-15

Superseded by UPSTREAM-DISALLOWED-TYPE-HANDOFF.md: named and primitive
components now pass the complete private 68-control gate. The target still
needs combined and installed acceptance; this historical checkpoint is not
the current implementation limit.

Clippy `disallowed_types` remains active and incomplete. Proposed FBL-API-030
is staged under `C:\fblint\build\disallowed-type-work`. Installed .241 still
has 591 open targets. No inventory disposition or installed image changed.

The [original matcher](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/disallowed_types.rs)
supports configured named and primitive type identities, optional reasons,
replacement advice and allow-invalid entries. Primitive coverage is part of
this target, not an optional later enhancement or a reason to call it closed.

## Implemented named-type policy

`fb_linter_denied_types.bi` matches resolved ENUM, UDT and TYPEDEF identities
against exact qualified compiler ownership. Same-named types in other namespaces
remain distinct. Aliases retain their own identity, not the identity of every
type with the same representation. Only source type references count, not the
forbidden type's own declaration or a variable/procedure with its name.

The existing bounded denylist format is reused:

```text
--disallowed-types "Forbidden.RecordType|Reason|Allowed.RecordType;Optional.Type|||allow-invalid"
```

Configuration uses the project's quoted-string format:

```text
disallowed-types="Forbidden.RecordType|Reason|Allowed.RecordType"
```

The staged builder adds the option field, initialization, valued-option
registration, config parser, effective settings, help, CLI parser, catalog,
contract retention, include, dispatcher and explanation. A real config test
caught the initially missing ConfigStringValue call; QA02's rebuild includes
that repair. The consumer is inert without a configured policy, works with
default selection when configured, and offers no replacement fix.

B/MR references cover aliases, enums, callback signatures, fields, qualifiers,
casts, queries, ordinary declarations and generated macro declarations.
Physical source revisions and decoded spellings are verified before atomic
publication. Configuration, traversal, source storage and findings are bounded.
Unknown paths and values pretending to be type paths refuse operationally.

On B73 a primitive policy such as DOUBLE also refuses, rather than silently
claiming no uses. That error currently reports an unresolved named type;
integrating primitive facts must replace it with actual primitive matching.

The fixed candidate slot is `fb_linter_disallowed_types_candidate.exe`.
Final named-type candidate SHA-256:
`F9CA1FEB93E228ACF8FA53D62E557C4046CB2831C649870CD69655E0DC9449AB`.
DISALLOWED-TYPE-QA02 passes 20 CLI controls and 16 independent models with
14 exact baseline sites: live/supplied, jobs 1/4, no fix, compilerless quiet,
five target frontends, four dialects, five BOM encodings, renaming, #LINE and
suppression. SHA-256:
B2058B1B6D26886FB5055229AF8AD0AEB4166EBAB542692DF9CC531A3E929511.
DISALLOWED-TYPE-POLICY04 passes 14 explanation/configured-default/unconfigured/
empty-policy/path/type-kind/alias/config-file/include/stale-source/capability
controls, including the explicit refusal of unsupported primitive policy.
SHA-256 742C931FEBD4FCB04A35AAE055F7D7B85955BF5F0C3EF580FE66C8A92303340E.
DISALLOWED-TYPE-QA02-BUILD is clean with zero frontend/later drift; all final
receipt pins match. Strict static lint of four BASIC inputs has zero findings.
All 34 checks pass for this deliberately incomplete named-type component.
Neither this named-type consumer nor that candidate is a whole-target handoff.
Do not map disallowed_types or promote it as complete while primitive coverage
is missing.

## Required primitive occurrence infrastructure

The staged `semantic-primitive-types.bas/.bi` observer and
`primitive-type-hooks.patch` fill a measured producer gap: primitive type
keywords have no named-type B/MR symbol identity. They cannot safely be found
by looking for LONG or DOUBLE in arbitrary source text, or by treating the
type of an inferred value as an explicitly written type.

The parser hook captures cSymbolType's actual base token before pointer and
length modifiers and observes its successful selected dtype. Named types and
callback containers are excluded; their nested primitive parameters/results
are separate accepted calls. Lexer probes and preprocessor queries without a
program ST owner are excluded. USTRING is included alongside existing native
primitive tokens. There is no AST layout or code-generation mutation.

The serial observer emits:

```text
K symbol <global> primitive-type-input:<detail-id>
    <statement> <source-context> <keyword-token> <final-dtype> <module-ordinal>
LOC source-context <source-context> primitive-type-input:<detail-id> <range>
MR symbol <global> <macro-invocation> primitive-type-input:<detail-id>
K symbol <global> accepted-primitive-type-count:<module> <count>
```

Payload separators are tabs, escaped through the existing model writer.
The final dtype retains native pointer/const bits, fixed-string selection,
explicit integer widths and the active dialect/target's INTEGER selection.
Detail IDs are globally unique; the final payload ordinal is contiguous within
the current module. The closure exists even for zero occurrences. Only full
models with macro provenance emit this family. Counts are bounded at one
million and rejected on overflow.

The patch only adds a parser include/capture/success callback and model
include/reset/finish calls. It was generated against pinned current sources;
it must be reviewed/rebased, not blindly applied over the owner's edits.
The existing Make source graph selects tooling/*.bas automatically through
its explicit tooling source group. No duplicate compiler source tree exists.

## Shared ownership and next actions

The integration owner currently reserves semantic-model.bas and capability118
for CF-013 provenance. This worker has not changed that file, the shared hook
header, parser source, Make inputs, readers or compiler binary. The staged
primitive patch is deliberately separate. Suggested capability119 is only a
proposal, not assigned or advertised by any current producer.

Next required work, without changing the target's scope:

1. Coordinate the three lifecycle hooks with the owner, adopt the new observer
   and parser hooks, and advertise a separate full-plus-macro capability after
   retaining the owner's capability118 work.
2. Qualify actual native producer emission and full/off code-generation parity.
   Include empty modules, multiple modules, aliases, pointers, CONST/UNSIGNED,
   explicit integer widths, fixed strings, callback nesting, macros, includes,
   #LINE, inactive input, preprocessor queries and all four dialects.
3. Add strict primitive-input retention/validation and primitive-name matching
   to the staged consumer. Validate closure, ordinals, selected dtype, keyword,
   ST/SRC/module ownership and every independent LOC/MR opening. Older or
   reduced models cannot establish primitive coverage.
4. Qualify the complete named-plus-primitive target on the actual combined
   tool, then installed acceptance and the durable inventory override.

`PRIMITIVE-TYPE-OBSERVER-FRONTEND05.json` proves clean native compilation of
the isolated observer, not linkage or emitted facts. SHA-256:
5693C94FA0889D9E8C0AC10A83CA3CB935BAA50AFFD5F024CA96498BC2C4F1A7.
`PRIMITIVE-TYPE-HOOK-FRONTENDS04.json` proves clean native frontends for the
patched parser and model, with zero source/header drift and shared sources
unchanged. SHA-256:
4A0315E8C00A491B15AF038B6E76A6E386CB0B0DDA6B25F98455BCF386635A0A.
No linked producer, reader acceptance, native runtime or whole-target proof
is claimed by these receipts. Scratch output is removed automatically.

<!-- end of UPSTREAM-DISALLOWED-TYPE-CHECKPOINT.md -->
