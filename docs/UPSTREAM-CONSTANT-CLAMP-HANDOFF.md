<!--
Project: fb-linter selected C numeric policy
File: UPSTREAM-CONSTANT-CLAMP-HANDOFF.md
Purpose: Hand off constant bounds in opposite selected C min/max calls.
Responsibilities: Semantic contract, exact qualification and bounded adoption.
This file intentionally does NOT install tools or credit the shared inventory.
-->

# Constant C min/max clamp, 2026-11-08

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private root:
`C:/fblint/build/constant-clamp-work`. Parent String iteration reset READY
`BBD713B73958C592630EF290A4965F4B6F191405DA9777D6C61BC0889A609A66`.

New explicit lint FBL-NUM-063 implements the useful C counterpart of Clippy
min_max. The upstream inventory's no-language-Min/Max rationale overlooks
the actual C fmin/fmax/fminf/fmaxf declarations in the SDK. This packet asks
integration to reconcile that row; it awards no official credit itself.

For example, selected C `fmin(fmax(x,10.0),5.0)` collapses the finite selected
input domain to 5.0. The provider requires exact external C aliases, accepted
C linkage/calling convention, two fixed ByVal floating formals and the matching
native result type. Selected ARG identities and native input edges establish
nesting and operand order. Compiler IEEE payloads supply finite bounds. Both
operand orders, both operations and both precisions are supported. Identity
floating wrappers and Single-to-Double widening preserve the proof. Equal
nonzero bounds qualify; equal numerical zeros do not because of sign ties.

The provider does not replace the expression or delete an evaluation. Unknown
NaNs, signaling behavior, argument effects, conversions and floating environment
effects remain part of the program. Advice explicitly asks for bound-order review
and preservation of those effects. The finite-domain claim does not promise a
universal bit-identical constant replacement. Narrowing needs a separate directed-
rounding analysis and remains quiet. Dynamic bounds, same-direction nesting,
nonstandard APIs, wrong signatures, user helpers and source bodies sharing C
aliases do not establish the C contract. External symbol interposition outside
the accepted source inventory remains an API-contract limitation.

Missing required facts, stale root/header bytes and publication failures refuse
atomically. A missing procedure-linkage row is distinguished from affirmative
non-C linkage, preventing partial findings. All files are verified even for a
clean root. Work, conversion depth, source bytes and publication sites are bounded.
Authored physical locations, including macro expansion and #Line, are retained.

Qualification: 46 focused checks on consumer `659B8B6C052AF125A056E2034BCE49A626DEF61A22E19A3B3C9BC60F47CC9DA7` and reused compiler
producer `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.

- 16 direct cases cover Win64/Win32/Linux, sixteen positive sites per
  target and quiet normal clamps, same-direction calls, dynamic bounds, narrowing,
  signed-zero ties and unevaluated SizeOf. Named/folded constants, default arguments,
  macros, #Line, continuations and colon forms retain exact locations. Six Unicode
  encodings, stable-v1 binary and Clang/LLVM/GAS64/GAS retain the expected sites.
- 9 damaged-model controls refuse with zero findings, covering required
  capabilities, constant payloads, native result/formal types, procedure linkage
  and selected inputs. Model detail counts are adjusted before admission.
- 13 checks cover automatic export, jobs, explicit/default membership,
  ignore, no semantics, unchanged fix mode, suppression and stale clean/dirty
  roots/headers. Two roots sharing one header deduplicate at jobs1 and jobs2.
  Native C/FreeBASIC execution checks 98 finite vectors and exactly one input
  evaluation. Eight quiet/signaling NaN operand-order observations retain actual
  floating flags without imposing constant-result assertions. Native output
  includes CONSTANT_CLAMP_NATIVE 98 1 and CONSTANT_CLAMP_ENV 8
  16.
- 7 checks preserve the exact sealed parent's NUM057 output on its
  canonical fixture, show that NUM057 does not cover this new unknown-input
  nested case, exercise joint selection and reject source C-alias bodies on
  all three targets. Neighbor finding locations and messages match exactly.
- One adoption check replays all 7 logical edits byte-exactly. Strict
  installed lint covers 31 BASIC files with 0 errors and
  9 exact baseline advisories. Registry discovery verifies
  lint ownership and 894 IDs/445 providers.

The streamed build took 108.312 seconds, with 833 pinned graph inputs,
891 actual includes, runtime checks enabled, zero diagnostics and zero
input drift. Existing compiler facts suffice; fbc, reader and wire-format changes
are zero. Nine link archives are reused in place without copies.

Adoption uses constant-clamp-consumer-adoption.patch and its exact preimages.
Seven logical edits add the focused provider and update the main include/explanation,
rule/check catalogs, dispatch and selected input/constant request gates. Nine
physical overlays include two unchanged include ancestors. Merge REGISTRATION01.json
into the reviewed policy and regenerate the combined catalog, dispatch, input
requirements and CHECK-ENGINES.csv. Preserve NUM057, peer additions and defaults.
The new provider remains explicit only; analyze ownership is unchanged.

Official Clippy checker, UI test/expected output and licenses are retained at
revision `aa80f9e2cf8e01661a1b679f65d3831b05b58c16` under upstream. Original recognition uses
resolved min/max identity, opposite nesting and ordered constants, with no
automatic fix. This implementation uses the actual FreeBASIC-selected C ABI,
including its finite/NaN/zero limits; it does not claim unrestricted Rust Ord,
custom type or method equivalence. The C API relationship is documented in the
GNU C Library manual, Miscellaneous FP Arithmetic:
https://sourceware.org/glibc/manual/2.41/html_node/Misc-FP-Arithmetic.html

Shared source application, combined/current-source acceptance, installation and
inventory credit are zero. Dedicated integration owns them. Sealing removes
generated C, assembly and objects, retaining one current consumer and one small
native checker. Sealed parents and peer work remain intact. No unrelated broad
tests ran. The full upstream-rule campaign remains active.

<!-- end of UPSTREAM-CONSTANT-CLAMP-HANDOFF.md -->
