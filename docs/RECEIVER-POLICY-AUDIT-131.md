<!--
    Project: fb-linter
    File: RECEIVER-POLICY-AUDIT-131.md
    Purpose: Record original method sites and exact receiver-use qualification.
    Responsibilities: Policy semantics, independent review scopes and evidence.
    This file intentionally does NOT claim a complete audit or installed release.
-->

# Receiver use policies

The qualified private ruleset 2026.10.131 completes five catalog reviews through
the existing `FBL-METH-002` diagnostic. The audit moves from 740 to 735 open:
421 deferred and 314 partial. FBC and the installed linter are unchanged.

## Compiler evidence and locations

Original procedure-typing receipts establish which native statement actually
defines a method. Canonical hidden receiver formal and body-variable identities,
compiler bindings and typed AST uses establish whether that exact instance is
used. Access through another object does not count as use of `This`; static
access does not either. Compile-time queries that name the receiver do count.

Statement ownership links a physical method-name binding to its definition.
Mapped locations are checked against the recorded raw source revision, including
continued headers, includes, `#line` remapping and UTF-8, UTF-16 and UTF-32 source.
A wholly generated definition is anchored to its real introducing macro call,
not an invented method-name column. The older physical-header and generic
instance-reference fallback implementations have been removed.

Missing definition, hidden receiver, body storage or source-location evidence
refuses the receiver analysis before findings are published. A regression test
removes a native body receipt and requires an operational failure with no
receiver findings, rather than treating missing storage as an empty method.

## Independent upstream decisions

clang-tidy excludes trivial bodies and certain C++-specific declarations. The
FreeBASIC policy keeps empty bodies quiet by default. The fixed producer rejects
same-signature overloads distinguished only by receiver constness, so no dead
C++ overload policy is exposed. [LLVM implementation](https://raw.githubusercontent.com/llvm/llvm-project/main/clang-tools-extra/clang-tidy/readability/ConvertMemberFunctionsToStaticCheck.cpp)

Clippy includes an empty method in its useful `unused_self` scope. Set
`--method-static-check-empty` or `method-static-check-empty=true` to enable that
review; the negative CLI switch overrides the configuration. Native `EXPORT`
methods remain exempt with `avoid-breaking-exported-api=true`, while an ordinary
public method is not mistaken for an explicit export. Rust trait and visibility
syntax is not inferred from FreeBASIC spelling. [Clippy implementation](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/unused_self.rs)

Pylint `R0201` is the old name of `R6301`, so those two catalog closures are
aliases, not two independent diagnostics. Ruff `PLR6301` is a related receiver
review. Native virtual, abstract and inherited slots remain exempt, as do special
methods, naked procedures and opaque assembly. Python decorators and descriptors
are not claimed as FreeBASIC features. [Pylint implementation](https://raw.githubusercontent.com/pylint-dev/pylint/main/pylint/extensions/no_self_use.py), [Ruff rule](https://docs.astral.sh/ruff/rules/no-self-use/)

All findings are advice to review `STATIC`. No signature, dispatch behavior or
established ABI is changed automatically.

## Verification scope

One private image passes 51 product cases and all ten affected regression suites.
The member and contract suites also observe native runtime behavior. Windows and
Linux target checks are compiler frontend evidence, not native Linux execution.
This is not a fresh full 126-suite run or an installation.

The build pins 178 production inputs in one source-only snapshot and reports
zero FreeBASIC errors with 22 GCC advisories. Supplementary installed-linter
advice covers nine changed FreeBASIC files, with zero errors and 35 warnings.
The receiver consumer's complexity advisory is retained because its validation
and atomic publication form one focused policy; it is not suppressed.

The deletion call for 3,358,522 bytes of owned probe and failed-test scratch was
rejected before execution. Those targets remain recorded and were not retried;
the current image, original sources and frozen inputs are retained.

See the [fixed-image qualification](UPSTREAM-AUDIT-RECEIVER-POLICY-131-QUALIFICATION.json)
and the [authoritative progress ledger](audit-progress.json).

<!-- end of RECEIVER-POLICY-AUDIT-131.md -->
