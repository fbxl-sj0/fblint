<!-- Project: fb-linter large ByVal parameter policy
File: UPSTREAM-LARGE-BYVAL-HANDOFF.md
Purpose: Hand over the private target-aware large aggregate input review.
Responsibilities: Upstream predicate, native proof, options and acceptance.
This file intentionally does NOT install tools or close inventory.
-->

# Large trivial ByVal parameters, 2026-10-16

Proposed explicit-only warning `FBL-API-037`, category `api`, adapts Clippy
[`large_types_passed_by_value`](https://rust-lang.github.io/rust-clippy/stable/index.html#large_types_passed_by_value).
The original [pass_by_ref_or_value.rs](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/pass_by_ref_or_value.rs)
and its large-value tests are retained under `build/large-byval-work`.
`upstream-sources.json` records URLs and exact downloaded SHA-256 values.
No differential Rust compiler/Clippy executable test is claimed. The separately
named small-reference rule is outside this reservation.

## Predicate and FreeBASIC mapping

The explicit source formal must be ByVal, with a fixed non-pointer aggregate
whose actual target byte size is strictly greater than the configured limit.
Scalar values, raw pointers and array descriptors are not aggregate copies.
Fixed arrays and nested aggregates inside a UDT contribute their real layout.
Unused immutable values remain eligible, matching upstream.

FreeBASIC does not require a `mut` binding annotation. Original destination
storage and all exported native body phases therefore establish whether the
value needs mutation or exposes its storage. Fields, compound writes and
self-assignment are checked before folding. Mutable ByRef calls, mutable
aliases, address escapes and opaque bodies prevent advice. Const-reference
calls, Const local aliases, native aggregate copies and Const method receivers
remain eligible. Reading a pointer field to write unrelated pointed-to storage
does not mutate the aggregate itself. An aggregate used only to compute an
index into another array is read, not the written destination.

The copy predicate is the compiler's `symbCompIsTrivial()` from
`symbols/symb-comp.bas`: no selected copy constructor, destructor or RTTI flag.
The native PARAMVARBYVAL body flag independently confirms that ABI decision;
non-trivial ByVal aggregates are instead lowered as reference body storage.
Formal, body and type byte sizes must agree, with finalized target layout.
Deleting lifetime relations cannot invent a valid trivial-copy recommendation
when native body storage disagrees. This is the native FreeBASIC counterpart
to Rust Copy; no name-based POD/RAII classification is used.

The original public interface policy is retained. Existing global
`avoid-breaking-exported-api` defaults to true. Only real PRIVATE linkage
establishes the default module boundary; UDT PRIVATE visibility alone does not.
Opting out permits public and ordinary member reviews, with an explicit manual
interface warning. Foreign alias/library/explicit convention headers,
virtual/abstract methods, overrides/reused slots and NAKED/opaque bodies remain
excluded. Implicit THIS is not an explicit ByVal candidate. Existing ByRef
inputs stay quiet.

No automatic passing-mode change is provided. ByRef As Const can alter aliasing,
temporary binding, caller effects and callback/public ABI contracts. A backend
may also eliminate a copy. The diagnostic requests measurement and review,
not a claim that a reference is always faster or behaviorally equivalent.

## Source and native contracts

Existing frozen B73 `bin/fbc-semantic.exe` supplies all facts. No compiler,
reader or RTL extension/build is needed. Original source mode receipts,
source assignment storage forests, direct-write observations, full selected
formals, native body phases, ABI headers and macro origins are mandatory.
The copied body variable must belong to the exact procedure and retain its
accepted type, size and native ByVal mode.

Actual standalone calls and address stores can exist only in a `pre-load`
phase whose preferred flag is zero. The rule inspects every PH/NP body phase
owned by the procedure. Detached expression snapshots have no such membership
and do not become body uses. Native phase membership loss refuses in core
validation; no heuristic preferred-phase-only fallback remains.

An implicit Const-method THIS has no written source formal-mode row. Its exact
G receiver identity establishes ByRef and its dtype establishes Const. Native
ARG passing-mode is not a replacement for that source contract. Source binding
and declaration identities select physical parameter names. Generated formals
report their actual macro invocation, while includes and #Line remapping retain
physical paths. Work and finding bounds, source fingerprints and an atomic
publication plan precede all diagnostics.

## Options and adoption

New CLI/config option `pass-by-value-size-limit` defaults to256 bytes. It accepts
non-negative signed64-bit byte counts, including zero and9223372036854775807,
without overflow. The comparison is strictly greater, so a256-byte aggregate
stays quiet at the default. Existing `--[no-]avoid-breaking-exported-api` and
its config key retain their shared behavior. Config, CLI override, settings and
help paths are supplied; no second API-protection setting is added.

The two modules are `fb_linter_large_byval.bi` and
`fb_linter_large_byval_inputs.bi`. `build_large_candidate.py` records exact
private include, dispatch, description, option/prototype/default/config/help/
settings/CLI, catalogue and full-native-retention hooks. Private generated
main/readers/catalogue and one fixed executable remain under the work folder.
The accepted image SHA-256 is `4941D41944EB214430330E9DDF4BF6799741C2764B2298191ECADF547E35BFA1`.

## Focused acceptance

`LARGE-BYVAL-READY01.json` combines51 final focused controls:
`LARGE-BYVAL-NATIVE02.json` (ten), `LARGE-BYVAL-CONTRACTS02.json` (sixteen),
`LARGE-BYVAL-EDGES02.json` (twenty-two) and three retained-model/source-lint
controls.

- Six exact main and five Win64/Linux or four Win32 boundary sites cover
  readonly/Const/unused values, nested fields, copies, Const calls/aliases and
  method receivers, pointer-field accesses and computed indexes. A64-pointer
  payload has512 bytes on64-bit targets and256 on Win32; it warns only above
  the configured boundary.
- Mutation, compound and folded self-writes, mutable calls/methods, raw/mutable
  reference escapes, managed lifetimes, pointers, descriptors, exact-size
  values, public ABI defaults and foreign conventions remain quiet.
- Jobs1/4, binary Win64, Win32/Linux frontends, physical remap, include/macro
  inputs, generated formals, renaming, suppression, unchanged fix bytes,
  automatic live models, empty units and disabled semantics pass.
- Missing/wrong logical G storage, direct-write observations, original storage
  groups/counted nodes, source modes and ABI/call/native capabilities, finalized
  layout and native phase membership refuse atomically. Contradictory type
  sizes and fabricated triviality against lowered ByRef storage also refuse.
- Default, zero, exact and maximum byte limits, API opt-out, config/CLI
  precedence, settings/help and invalid negative/fractional/overflow/text values
  pass. A bounded native executable compares ByVal and Const-reference results
  with unchanged caller storage; no performance benchmark is claimed.
- Both retained real full models reproduce their independently marked sites.
  All five authored FreeBASIC files have clean strict source lint.

Earlier receipts document the preferred-phase false positives and an overly
specific option-error assertion. They are superseded, not additional final
controls. The fixed private build is warning-clean and accepted hashes have
zero drift. Accepted private inputs are frozen after the ready receipt.

Dedicated integration owns shared adoption, combined/installed acceptance,
promotion and inventory/generator credit. No shared compiler, objects, RTL,
reader, main, catalogue, version or installed image changed. No whole-source
or inventory credit is claimed.

<!-- end of UPSTREAM-LARGE-BYVAL-HANDOFF.md -->
