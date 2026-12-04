<!--
Project: fb-linter upstream audit
File: UPSTREAM-INTEGRAL-STORAGE-HANDOFF.md
Purpose: Preserve the qualified scalar storage/effect prerequisite.
Responsibilities: Exact native proof, source pins and outstanding acceptance cases.
This file intentionally does NOT close MmapWriteExec or authorize promotion.
-->

# Scalar storage and call effects

This supersedes the4F18 prerequisite in
[UPSTREAM-INTEGRAL-VALUE-ARITHMETIC-HANDOFF.md](UPSTREAM-INTEGRAL-VALUE-ARITHMETIC-HANDOFF.md).
All four STORAGE-REMAINING01 cases now pass. MmapWriteExec / proposed
FBL-SEC-028 remains incomplete; the accepted audit count stays590 open
(314 deferred and276 partial, with381 mapped and2131 not applicable).

## Implemented facts

The native value provider now distinguishes untrackable typed storage from
tracked storage that calls may modify. BYVAL scalar parameters own copies
and start unknown, just like automatic scalars. Explicit assignments can
establish their values. BYREF/BYDESC/instance/result slots remain separate.

Explicit stores to shared, static and external scalars can now establish
program-point values. Address observations mark an automatic scalar as
call-clobbered rather than permanently unknown. Type-punned or offset VAR
snapshots still prevent interpreting it as a complete typed scalar.

Calls discard accessible-storage facts while retaining caller-private copies.
A nested argument call discards accessible facts in a bounded scratch copy
before the value query; the accepted incoming solution is not mutated.
Copybacks, unsupported writes and opaque flow remain conservative barriers.
This is not a claim of callee purity or interprocedural value analysis.

Direct writes to possibly aliased storage invalidate possible peer facts.
The native fixture declares two different external BASIC symbols with the
same C alias; writing2 through the second symbol must not leave a stale6
through the first. A fresh store to the first symbol restores its own value.

A store to a separately owned local pointer is not a write through that
pointer. The destination check requires source/local ownership, exact native
datatype/subtype, zero byte offset and matching storage extent. NT field5
is nominal subtype and field6 is pointer depth. The actual pointer fixture
has subtype0, depth1 and extent8; comparing depth with subtype was a real
implementation defect caught by the fourth acceptance case and corrected.

The existing1024-variable,131072-cell, depth64 and charged-work bounds remain.
There is no source parser, unbounded allocation, shared cache or new compiler
fact/capability. No fbc change or rebuild was required.

## Qualified snapshot

| Input | SHA-256 |
| --- | --- |
| private `fb_linter_write_exec_candidate.exe` | `D435F606380D9E0273625A39680BF6462B7F847073956580099BD3DAC4F8FDF3` |
| private `fb_linter_integral_value_flow.bi` | `BFB7DF8635848B1E3C2C3BB1252E03F794A51E7E82A3272F4C4D776C37A4BA84` |
| unchanged rule module | `186B52D236430A6EB476FDA0EC8D4D28A30DB7E10BEC5BE3C6179EFD891AEE5F` |
| unchanged arithmetic leaf | `D4F01D5EA916130D06367323B8BD82B4718CA9CBA6E72455266AE1097DD83163` |
| unchanged producerB73 | `B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8` |

`WRITE-EXEC-STORAGE-QA03-BUILD.json` records the actual O0/-exx/-mt build.
It has zero compiler output/warnings, frontend drift and later source drift.
Final source comparison also has zero drift. No executable or comment edit
was made after qualification. Keep the source inputs stable for owner review.

## Focused acceptance

The current image passes49 CLI controls with27 independently validated
native models and zero focused-input drift:

| Receipt | Cases | Models |
| --- | ---: | ---: |
| `WRITE-EXEC-STORAGE-MATRIX01.json` | 13 | 8 |
| `WRITE-EXEC-FLOW-STORAGE01.json` | 14 | 10 |
| `WRITE-EXEC-VALUES-STORAGE01.json` | 12 | 5 |
| `WRITE-EXEC-CORE-STORAGE01.json` | 10 | 4 |

The storage fixtures contain the original four required sites plus nine
additional positive sites and real call/alias/overwrite counterexamples.
They cover jobs1/4, text/binary/live models, Linux32, FreeBSD, macros, physical
remaps, UTF16, joint-root collection, healthy wire rewriting and missing
consumed global-type refusal. The prior arithmetic, caller-private, branch,
loop, ABI, interposition and reporting controls pass on the same bytes.

All16 authored BASIC inputs pass installed strict source-only lint with zero
errors/warnings/information. This is not semantic self-lint or full-tree proof.
The arithmetic leaf is byte-identical to its prior7548 native runtime
comparisons/20 boundary controls, so that unchanged unit was not recompiled.
The unchanged broad platform matrix was not repeated.

Keep failed receipts intact. STORAGE-REMAINING01 is the original zero-of-four
probe; STORAGE-QA01 and QA02 each find three of four before the complete
owned-pointer-destination repair. QA03 finds all four. Their failures were
not relabelled or removed.

## Next concrete gaps

`test_write_exec_regions_gap.bas` and
`WRITE-EXEC-REGIONS-REMAINING01.json` preserve a new valid native model with
zero of four required sites found:

1. A value stored through a reference parameter and read through that reference.
2. A stored scalar field.
3. A stored fixed-array element.
4. A known source function returning constant protection bits.

These are real remaining target cases, not malformed models or regressions
hidden by a zero process status. They need region/store identities and call
result facts beyond the current scalar-variable slots. Symbolic path
refinements and nested executable-prefix handling also remain outside the
proof. The solver joins definite facts; it is not Clang's path-sensitive
state engine. Do not describe this component as whole-target acceptance.

A follow-up region provider must keep exact native base/offset/type identities,
invalidate potentially overlapping storage on unknown writes/calls, and avoid
treating two parameter or external symbols as disjoint merely because their
IDs differ. Preserve the accepted scalar/private-copy behavior and atomic
publication when adopting any stronger model.

The integration owner retains common source/readers/catalog/version/inventory,
combined qualification and installation. No shared or public image changed;
the installed linter remainsBD09C9B7 and compilerB73. All owned handles are
terminal. Disposable C/ASM/object/model outputs are cleaned; there is one fixed
worker image and no duplicate tree or executable archive chain.

<!-- end of UPSTREAM-INTEGRAL-STORAGE-HANDOFF.md -->
