<!-- Project: fb-linter native container representation policy
File: UPSTREAM-SIZEOF-CONTAINER-HANDOFF.md
Purpose: Hand over the private original-query container-size implementation.
Responsibilities: Exact predicate, source hooks and bounded acceptance evidence.
This file intentionally does NOT install tools or grant inventory credit.
-->

# Dynamic string descriptor SizeOf, 2026-10-15

Proposed explicit-only warning `FBL-STR-030`, category `str`, adapts clang-tidy
[`bugprone-sizeof-container`](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/sizeof-container.html).
The original [SizeofContainerCheck.cpp](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/bugprone/SizeofContainerCheck.cpp)
matches expression SizeOf on selected standard containers and excludes fixed
array/bitset types and sizeof-expression division/modulo denominator patterns.
Both original checker files are retained in `build/sizeof-container-work`.
This is source-backed adaptation, not a differential clang-tidy executable test.

FreeBASIC's native dynamic `String` and `UString` are length-bearing containers.
Their SizeOf expression reports descriptor bytes. Native runtime assertions
show a Win64 descriptor remains24 bytes while the String length changes from3
to1024 and the UString length changes from3 to10. Len is the content length.
The diagnostic acknowledges intentional descriptor layout queries. No fix is
offered because changing bytes to content length can change intended behavior.

## Predicate and compiler contract

The consumer reads accepted `size-query-inputs`, original expression/statement
ownership, native operand type/subtype and target Y widths. Every query is
validated before classification. A contradictory input dtype must refuse the
whole context, rather than silently losing one warning. Original size-query H
edges independently expose removal of a complete K query group. Original EX
counts reject omission of a ratio operator. Finding publication is atomic.

Only expression queries on native datatype17 String or26 UString, without
pointer indirection or a UDT subtype, qualify. Their exact compiler constant
must equal the target descriptor storage size. Variable, alias, parameter,
field, array-element, dereferenced-pointer and returned-value expressions are
covered. No source type-name or custom-container method matching occurs.

Type queries, whole arrays, pointers themselves, String*N, ZString, WString,
literals and Len queries stay quiet. A query remains reviewable inside an
unevaluated outer expression. The original ratio exception follows grouping
and casts and requires an expression SizeOf numerator; a type numerator or
an intervening arithmetic operation does not establish that exception.
FreeBASIC integer division is included alongside division and Mod.

Mapped physical LOC ranges drive exact query positions. Actual generated
queries use their MR invocation origins. Includes, remapping and suppression
keep physical ownership; source fingerprints must still match.

No compiler or reader extension is required. The existing producer
`bin/fbc-semantic.exe` supplies String facts. The frozen signed-Byte private
producer `build/signed-byte-work/fbc-signed-byte.exe` additionally supports the
current native UString language feature. It is reused without changes or a
new compiler build. Preserve that packet's compiler facts during integration.

## Adoption

`build/sizeof-container-work/build_container_candidate.py` contains exact
include, context dispatcher, description, catalogue and full-native-retention
hooks. The sole authored rule module is `fb_linter_sizeof_container.bi`.
All generated main/reader/catalogue copies remain private. The fixed candidate
is `build/sizeof-container-work/fb_linter_sizeof_container_candidate.exe`,
SHA-256 `A1922AEC36203A37F37FC48D8A41087204160D343B824C83A6867F1088100EBD`.
There are no new options or source rewrites.

## Focused acceptance

Final evidence is `SIZEOF-CONTAINER-READY01.json`, combining35 focused controls:

- `SIZEOF-CONTAINER-NATIVE02.json`: ten controls, nine exact baseline sites,
  jobs1/4, Win64 binary, Win32/Linux text, physical remap, include, macro,
  live generation and empty-unit acceptance.
- `SIZEOF-CONTAINER-CONTRACTS02.json`: eleven controls, healthy raw-wire
  roundtrip plus missing/contradictory queries, ranges, values and capability,
  omitted counted ratio and bindings-only atomic refusal.
- `SIZEOF-CONTAINER-EDGES02.json`: eleven controls, seven boundary sites,
  three Unicode sites on Win64/Win32/Linux, new-producer compatibility,
  renamed bindings, unchanged fix bytes, live suppression, disabled semantics
  and two executed native runtime proofs.
- The ready receipt validates both retained real full models against exact
  source sites and records clean strict source lint for all six authored FB
  files. Private compilation is warning-clean and its pinned inputs are stable.

Earlier NATIVE01/CONTRACTS01/EDGES01 retain exploratory evidence. CONTRACTS01
exposed the operand-type consistency omission, fixed before the final build.
EDGES01 expected the wrong disabled-semantics summary counter; its final
controller expects the observed disabled/unavailable count without an
operational error. These are not additional final controls.

Dedicated integration owns shared adoption, actual combined/installed
qualification, promotion and inventory/generator disposition. This packet
claims no installed change, whole-source sweep, native Linux execution or
inventory credit. Earlier accepted medium-worker packets stay frozen.

<!-- end of UPSTREAM-SIZEOF-CONTAINER-HANDOFF.md -->
