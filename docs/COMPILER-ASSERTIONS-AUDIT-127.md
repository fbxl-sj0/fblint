<!--
    Project: fb-linter upstream audit
    File: COMPILER-ASSERTIONS-AUDIT-127.md
    Purpose: Document compiler-owned assertion propositions and query boundaries.
    Responsibilities: Explain independent policies, source evidence and accounting.
    This file intentionally does NOT claim framework-wide or installed coverage.
-->

# Compiler-owned assertions

Qualification passed on the fixed private image. Eight whole upstream entries
close, reducing the authoritative backlog from **760 to 752**: 421 deferred and
331 partial. There are 226 mapped and 2,124 not applicable entries out of 3,102.
No entry is reopened or newly judged inapplicable. Pylint W1503 remains partial.
This is private audit progress, not an installed release.

## Independent propositions

| Policy | Required evidence |
| --- | --- |
| FBL-TEST-006 | Compiler-constant condition with constant original operands |
| FBL-TEST-007 | Compiler-confirmed always-failing enabled condition |
| FBL-TEST-008 | Actual builtin assertion receiving a complete string literal |
| FBL-SEC-023 | Explicitly selected occurrence of a removable builtin assertion |

Recognizing an assertion does not prove all four claims. For example,
`Assert(False AndAlso runtimeValue)` always fails when enabled, but its
original runtime operand prevents recommending it as a compile-time invariant.
`Assert(runtimeValue)` belongs to the removable-assertion policy without being
constant or proven to fail. A valid comparison between string constants can
be a constant numeric condition; passing a string literal itself is different.

Compiler-owned macro definitions identify Assert and AssertWarn, or __ASSERT
and __ASSERTWARN in QB. Source redefinitions and ordinary functions with these
names do not acquire builtin behavior. Nested macro invocations retain their
original physical reporting sites. Inactive branches and unused definitions
are not assertion occurrences. Compile-time #assert is not removable.

The constant-invariant policy follows the useful concern of
[clang-tidy's static-assert check](https://clang.llvm.org/extra/clang-tidy/checks/misc/static-assert.html)
and [Clippy's original-operand constant analysis](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/assertions_on_constants.rs).
The deliberate-failure policy is distinct, as in
[Ruff B011](https://docs.astral.sh/ruff/rules/assert-false/).
[Ruff's PT015 implementation](https://raw.githubusercontent.com/astral-sh/ruff/main/crates/ruff_linter/src/rules/flake8_pytest_style/rules/assertion.rs)
does not restrict its falsy-assertion predicate to test functions. The earlier
inventory description of that restriction was incorrect.

## Disabled assertions and equivalent queries

Without -eassert, the compiler preserves assertion macro arguments but does not
parse them into runtime expression trees. The linter does not evaluate those
arguments with a second BASIC parser. One bounded secondary query asks the same
pinned compiler to parse the same source with -eassert.

The query must preserve the target, dialect, backend, macro occurrences and
arguments, source bindings including constant values, and every retained
non-assertion statement and pre-load AST node. Generated assertion statements
are excluded from that comparison, not arbitrary user code. Both models verify
current source bytes. The primary model is restored on success or refusal.

A conditional branch selected through __FB_ERR__ can change when -eassert is
added. Changed macro arguments, changed non-assertion code, changed constants
and implicit declarations are explicit refusal tests. A disabled argument that
cannot compile when enabled is not silently assigned an invented type or value.
Missing required capabilities, arguments or original condition receipts refuse
the family atomically. There is no compiler-less constant-name fallback.

## String and security policies

FreeBASIC does not use Python's nonempty-string truthiness. A literal string
assertion condition is invalid when assertions are enabled. FBL-TEST-008 adapts
the concern behind
[Pylint W0129](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/assert-on-string-literal.html)
without copying that different language behavior. Parentheses, adjacent
literals, escaped and raw forms, and five BOM encodings are checked. Compiler
wide string constants use the wide-units value tag; the encoding tests caught
and fixed its omission from constant-operand recognition.

FBL-SEC-023 is opt-in. Like
[Ruff S101](https://docs.astral.sh/ruff/rules/assert/), it reviews actual removable
assertion occurrences, not just constant conditions. It does not assume that
every assertion is a security check. No policy automatically rewrites source
or substitutes a guessed test-framework API.

[Pylint W1503](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/redundant-unittest-assert.html)
also recognizes framework assertion methods. The builtin macro policies do not
establish those method identities, so that entry remains partial.

## Adjacent infrastructure repairs

The broader regression run exposed a pre-existing native-call problem.
Three default-profile fixtures reproduced the same error on the .126 image:
an unrelated runtime call had several different original source observations,
which caused the entire native-call index to be rejected.

The index now retains ambiguity on the affected call. A matched, enabled
security or close-on-exec policy still refuses an ambiguous candidate before
reading its arguments or publishing sites. Unrelated calls no longer prevent
checking the rest of the program. Contradictory selected-call observations are
negative product controls. This repair is not a new catalog closure.

The Boolean replay symbol provider also reads the schema's actual source-origin
field, so equivalence retains source binding names. Two stale Boolean fixture
markers expected the IF token when the compiler mapped generated conditions to
their physical SixClauses and EagerPair invocations. The fixture names each invocation
explicitly; it does not accept arbitrary columns or derive expectations from
linter output.

## Evidence and resource scope

The build uses one private output slot and one source-only frozen snapshot.
Tests pin their inputs independently; this is not an all-input frozen release
snapshot. All 173 production inputs match their frozen build bytes, totaling
4,929,852 bytes. Builds reuse the existing compiler, and no FBC source or
installed tool is changed by this batch. Linux coverage is frontend evidence,
not Linux runtime execution.

The image passes 38 assertion product cases, 39 native security cases, 34
close-on-exec cases and 49 native unsafe API cases. A full strict default-profile
smoke confirms 21 exact assertion sites with no opt-in security occurrence
findings. All twelve selected suites pass on this same image. The primary
twelve-suite gate passed eleven suites; a second stale Boolean marker was
corrected and only that suite rerun, passing all 42 cases. Both gate receipts
remain intact. This is not a fresh run of all 122 registered suites.

Installed fblint checked ten production BAS/BI files and six fixtures with
strict Windows advice and narrow suppressions honored. It reported no errors.
Include, isolated-scope, complexity and intentional fixture advice remains;
one unused query local is harmless and left without a dummy read or suppression.
The complete checked compiler build passed with 22 generated-C advisories.

See the [fixed-image qualification receipt](UPSTREAM-AUDIT-ASSERTIONS-127-QUALIFICATION.json),
[individual mapping decisions](assertion-mappings-127.csv), and
[reconciled progress ledger](audit-progress.json). Repairs to shared providers
and test expectations do not add catalog closures.

Cleanup removed 32 owned regenerable probe and failed-run files, 2,622,759
bytes. Sources, the current image, frozen build inputs and qualification
evidence remain. Earlier policy-rejected cleanup targets were not retried.

<!-- end of COMPILER-ASSERTIONS-AUDIT-127.md -->
