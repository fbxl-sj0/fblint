# Native casts and original expression-use infrastructure

File: UPSTREAM-AUDIT-114-NATIVE-CASTS.md

This batch replaces FBL-NUM-037's physical conversion-site approximation
with the compiler's original parsed cast and operand. The fixed-image gates
and qualification preflight pass; the qualification receipt records one whole
upstream closure, Ruff:RUF046. The reconciled count is 806 open entries:
430 deferred and 376 partial, down from 807. Infrastructure is not a separate
closure. The broader Clippy and clang-tidy cast entries remain open.

## Native proof

An EX cast supplies the original operand, rather than a lowered or folded
replacement. The consumer requires exact native dtype, nominal subtype,
pointer depth, qualifiers, primitive type and storage width. Equal-width Long
and Integer are not interchangeable. Both snapshots must also retain the same
node class, storage symbol and constant value when present. Numeric and enum
CONST nodes require their target-correct constant payloads.

Exact scalar, same-enum and pointer casts can retain the operand's storage.
FBC's astNewCONV first calls hCheckSameTypeCONV, which returns the original
node when the full type and subtype agree. These casts do not introduce the
reference copy that an arithmetic identity can introduce. Different nominal
types, qualifier changes, user conversions and unindexed array designators
do not satisfy this policy. Object/string conversion and alias-intent policies
are not inferred from equality of storage widths.

Scalar SizeOf/TypeOf inputs and constant/default initializers are also covered
when the original native cast proves exact preservation. An emitted runtime
node is not a prerequisite for that proposition. The advice retains the
operand and grouping; it never drops evaluation or applies an automatic edit.

## Shared infrastructure

SemanticValueCastPreservesStorage owns the type/value/storage proof. The
existing reference-copy traversal also accepts native Cast/CPtr wrappers whose
eliminated conversion has no E operator concept. An original EX cast, not the
spelling or absence of a binding, proves wrapper ownership. User conversions
still stop traversal.

fb_linter_semantic_expression_uses.bi provides a separate positive membership
index for future consumers. It starts from validated H node-to-expression
roots, follows original EX operands and native predecessor links, and uses
caller-owned row-index bitsets for one accepted model epoch. It does not walk
unevaluated size-query operands. Missing membership is not evidence that an
expression is dead, unreachable or side-effect-free. NUM-037 does not need or
use that index. It is tested as infrastructure, not counted as a rule closure.

Budgets are checked before decrement, including signed-minimum inputs. Stale
epochs and invalid scratch are refused. The schema reader additionally rejects
H source-expression roots without a genuine same-module node and expression.
Reporting verifies fresh source hashes and decoded coordinates, uses verified
invocation anchors for macros, deduplicates sites and stages atomically.
Explicit or required native-cast analysis refuses damaged/unsupported evidence
with an operational error, not partial cast findings. Optional older providers
skip this policy without restoring its retired source-range approximation.

## Upstream scope

[Ruff RUF046](https://docs.astral.sh/ruff/rules/unnecessary-cast-to-int/)
asks whether an integer conversion is unnecessary. In FreeBASIC, the useful
proposition is an exact native integer conversion; Python library/function-name
assumptions are not copied. The native proof also covers unrelated primitive,
same-enum and pointer casts under the existing NUM-037 rule.

[Clippy unnecessary_cast](https://rust-lang.github.io/rust-clippy/master/index.html#unnecessary_cast)
also proposes typed-literal replacements when source and result types differ.
Those replacements are not implemented here. That entry remains partial.
Clippy's trait conversion and transmute checks also remain partial; an ordinary
FreeBASIC cast does not establish their other useful propositions.

[clang-tidy readability-redundant-casting](https://clang.llvm.org/extra/clang-tidy/checks/readability/redundant-casting.html)
includes alias-intent and bitfield/implicit-conversion policy. Native primitive,
same-enum and pointer proof supplies a real subset, not qualification of the
whole entry. The entry must remain open.

## Qualification boundaries and producer limitation

The fixed-image gate passes 21 native policy cases, 50 product cases including
ten damaged-model refusals, 28 API guards and 27 actual Windows runtime controls.
It covers four dialects, Win32/Win64/Linux frontends, six encodings,
compile-time/default initializers, dispatch, decoded suppressions, duplicate
roots, macros, independent bindings and retained storage. The original-use
index has a positive native-root control and a size-query nonmembership control;
the latter is not a dead-code proof.

Seven modern and six compatible-producer affected suites pass against the
same final candidate, SHA256
1205C5545483D9BC741AA22420D8BAF6E6DD290BB381AD2A203818B8208D44FB.
The build has no FreeBASIC warnings and the same 13 normalized inherited GCC
warnings as .113. Source lint checks 16 current inputs with no errors; all 53
advisories are reviewed, including two newly crossed branch-budget metrics.
It is not a fresh 110-suite aggregate or native Linux execution. Exact pins
and scope are retained in UPSTREAM-AUDIT-114-QUALIFICATION.json.

The pinned B32F02EE producer's -pp replay duplicates a formal array index:
Items(0) becomes Items(0)(0). An unrelated Boolean replay then fails compilation
on the broad native-cast fixture. Selected cast tests cover that array; default
profile and older optional-producer dispatch use an independent scalar fixture.
This producer limitation is recorded, not repaired or presented as a clean
broad-profile run. The concurrently edited compiler tree is untouched.

No shared executable is installed or overwritten. Builds use one candidate
slot and SSD scratch; executable archives are not created.

<!-- end of UPSTREAM-AUDIT-114-NATIVE-CASTS.md -->
