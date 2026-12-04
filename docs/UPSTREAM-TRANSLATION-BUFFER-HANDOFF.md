<!-- Project: fb-linter semantic rule migration
File: UPSTREAM-TRANSLATION-BUFFER-HANDOFF.md
Purpose: Hand over compiler-backed printf-buffer translation ordering.
Responsibilities: Predicate, guarded flow contract, native evidence and adoption.
This file intentionally does NOT install tools or grant inventory credit.
-->

# Printf buffers before translation, 2026-11-07

Private root: `C:\fblint\build\translation-buffer-work`.
Parent: `build/xml-parser-policy-work/XML-PARSER-READY01.json`, SHA256
`4FF11D88E6C39376FFF42EDB3B11C9338DC24355CABDFB09A8F9002AE806B61D`.
New explicit analyzer rule: `FBL-STR-043`, category `string`.

## Predicate and original policy

[Ruff INT003](https://docs.astral.sh/ruff/rules/printf-in-get-text-func-call/)
reviews printf-style substitution performed before a translation lookup. The
original rule is retained at Ruff commit
`6f86f83bf58cbf80af51536c4b4e9de8697af177`, with source URL/hash and licenses
in `upstream/PIN01.json`. Native counterparts for concatenation and direct
Format calls already exist as STR-040/041; they remain separate.

The FreeBASIC implementation follows actual compiler-selected `sprintf` and
`snprintf` output into a selected GNU message argument. All six gettext-family
contracts and their libintl_ aliases have exact message ordinals, return and
parameter ABIs, including target C unsigned-long counts and CDECL variadics.
An ellipsis is an untyped formal marker and correctly has no NT value type.
Missing fixed-formal types are errors; an unsupported declaration is quiet.
Source bodies with the same external alias, indirect/C++ calls, domains and
count arguments cannot become message findings through their spelling.

Each analysis tracks an automatic fixed narrow ZString buffer and local pointer
aliases through a complete native procedure graph. Formatting must reach the
lookup on every incoming path. Branches, loops, GOTO, ordered argument evaluation,
pointer rebinding and lookup-before-format cases use actual compiler edges.
Conditional arms get independent states. Writes clear the content proof; escaping
addresses prevent later claims of exclusively local storage. Ambiguous aliases
are not exact buffer addresses. A lookup can return its unchanged input, so its
result remains a possible alias instead of being assumed independent.

Known snprintf extents must exceed one byte and fit the fixed buffer. Zero
does not write; one writes only termination. Unknown/excessive extents cannot
establish formatted content. This is ordering advice: success, truncation,
format validity and error handling remain separate obligations. There is no
automatic reorder or source fix.

Dynamic/shared/managed/wide buffers, aggregate or scalar content copies, general
offset ranges, complex conditional guard forests, varargs-list APIs and custom
wrappers remain open. External linker interposition beyond the actual compiler
model is not resolved. This bounded native counterpart does not close all INT003
or all translation-order cases.

## Guarded native flow provider

The existing graph provider correctly treated nested transfers as opaque for
consumers which do not evaluate conditional EV guards. That hid a case where
both IIf arms format a buffer. The new optional `GuardedConditionals` argument
to `SemanticFlowIndexBuild` accepts a stronger view only for consumers which
evaluate those guards independently. Its default remains zero.

`fb_linter_semantic_flow_conditionals.bi` validates the native conditional,
sequence, condition, result and arm ownership, independent true/false/result EV
receipts, exact false-label agreement and same-procedure native label identity.
A block is refined only when every otherwise opaque embedded transfer has
this proof, with no assembly or unrelated jump table. Missing required receipts
refuse the query. Complex unsupported shapes retain opacity.

The shared conservative control index/cache is never modified. Four provider
checks prove guarded positive behavior, unchanged conservative mutex behavior,
exact parent parity and both consumers sharing one model/cache. Existing flow
users retain their prior behavior. All state is model-local, bounded by work,
symbol/buffer counts, expression depth and a 32 MiB incoming-state ceiling.

Existing compiler facts suffice; no compiler or serialized schema patch is
required. Reused producer SHA256:
`5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC`.
The inherited producer boundary in `UPSTREAM-ASSERTION-REPLAY-HANDOFF.md` still
applies. This does not qualify the current shared compiler postimages.

## Native proof and qualification

The actual GNU libintl 1.0 DLL loads a tiny generated MO catalog. Seven observed
results distinguish `number 7` from `nombre 7` when formatting order changes,
verify pointer aliases and overwrites, expose plural output as the lookup key,
and execute both IIf choices with different resulting values. No gettext or
printf behavior shim is used. The same private producer compiles the BASIC
object; the SDK driver only links it with the locale/catalog support object.
Loaded DLL, import library, header, catalog, objects and executables are pinned.

All 64 focused checks pass: flow 4, calls 6, scope 8, contracts 24, provider 4,
workflow 8, actual modules 3, native execution 1, registry 5 and adoption 1.
The focused cases cover 27 flow scenarios on Win64 text/binary, Win32 and Linux;
12 lookup aliases and every singular/plural/domain position on those models plus
FreeBSD and Darwin; source macros, mapped includes, three BOM forms, three positive
dialects, incompatible signatures and source interposition. Twenty-three damaged
or unavailable contracts refuse atomically after a passing baseline, including
independent conditional targets and evaluation guards. Workflow, actual two-module
ownership, registration, default exclusion, exact parent XML parity and adoption
receipts are sealed by `TRANSLATION-BUFFER-READY01.json`.

Final consumer SHA256:
`CA36250B53C56053953B9C29C3CE43E5A1FC10FDD9A9A98930B0B1F86155C27F`.
The final build takes 107.030 seconds, with zero diagnostics or tracked source
drift, 805 graph inputs and 863 actual includes. One current consumer and one
small native proof image are retained; compiler/SDK/library inputs are reused.
The initial prototype exposed the opaque-IIf gap. Its receipt remains historical
and no old executable archive is kept. Later qualification uses only the final
image. A C support-name link mismatch was corrected with exact BASIC aliases.

During preparation, shared `fb_linter_procedure_typing.bi` changed. Exact parent
bytes `98F28EFB1F720DDEFD2FF35DE44CDECD82A668CA7505C03E5C93921522AA90E9`
were recovered from an existing C-tree packet and frozen before the final build.
`RECOVERED-SOURCES01.json` records original and retained paths. Shared peer edits
and sealed ancestors remain untouched; retaining unchanged bytes creates no
adoption delta.

Strict installed source lint covers 67 BASIC files with zero errors and seven
inherited advisories: the existing long help line and password-policy names/text
in main and generated catalog/dispatch. New rule, provider helper and fixtures
have no findings. No suppression or identifier obfuscation was added.

The exact twelve-file adoption patch and source lint receipt accompany READY.
Five generated registry surfaces must be regenerated after combined composition.
Dedicated integration owns shared adoption, current-source/combined acceptance,
installation and official mappings. Shared application, acceptance, installation
and inventory credit are zero. The overall audit remains active.

<!-- end of UPSTREAM-TRANSLATION-BUFFER-HANDOFF.md -->
