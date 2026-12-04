<!--
Project: fb-linter assertion policies
File: INTEGRATION-271-MUTABLE-ASSERTIONS.md
Purpose: Record precise mutable-input selection and independent macro ownership.
Responsibilities: Native policy scope, upstream applicability and qualification limits.
This file intentionally does NOT claim a complete backlog or broad speed parity.
-->

# Mutable assertion inputs, 2026.10.271

Ruleset .271 is installed and accepted: 128 complete and 458 open out of the
original 586 entries. Clippy mutable assertion inputs map to the existing
native rule with its optional precision policy. Pylint W1503 is inapplicable
to the native language and runtime. No rule ID or provider was added. The
compiler, reader and runtime libraries are unchanged.

`assertion-mutable-inputs-only=true`, or `--assertion-mutable-inputs-only`,
narrows existing `FBL-TEST-001` to selected mutable call inputs. The option is
off by default. `--no-assertion-mutable-inputs-only` restores the general
compiler call-safety predicate and overrides project configuration. General
call-safety advice remains useful for calls with no mutable formal, including
routines that can affect globals or external state.

The native visitor indexes formal passing modes once per accepted model, then
uses each argument's selected formal identity and normalized type qualifiers.
It checks writable references, array descriptors, hidden receivers and writable
pointer levels. A const pointer value can still expose writable data; a mutable
reference can still rebind a pointer to const data. Const references and const
receivers stay quiet. Value arguments and untyped varargs have no declared
mutable input unless a separate typed formal establishes one. No body-based
purity inference or source-name matching is added.

The same visitor and bounded checked query handle enabled and disabled builtin
assertions. Nested calls, selected overloads, virtual and indirect signatures
use their actual compiler identities. There is no additional rule ID, provider,
expression parser, frontend or framework. The formal index uses dense row keys
and bounded byte storage; it avoids rescanning all formals for every call.

On the initial private core, the main fixture reports fifteen sites under the
general policy and eight under the filter, in both assertion build modes. Seven
readonly sites are independently annotated. The edge fixture reports seven
general and three filtered sites, including selected overloads, virtual receivers
and foreign varargs. Configuration precedence, lint/analyzer ownership,
source-only silence, no automatic rewrite and retained text/binary inputs also
passed. These sixteen controls belong to the initial private image, rather than
an installation claim.

The maintained assertion suite now has seventeen cases and 109 expected findings,
including the original seven cases and their unchanged oracles. The attempted
old-core baseline passed its selected fifteen-site case, but failed its full
default scan. That incomplete suite run is uncredited. Real rule bisection
isolated the failure to `FBL-DECL-002` type-hint capture alongside indirect-call
analysis. The analyzer passes alone.

The compiler's optional hint capture attaches an `identifier-type-hint:` receipt
and a generic `reference-` receipt to one macro symbol use. The indirect-call
consumer counted both as separate references and rejected valid ownership.
The fix counts generic reference receipts alone. Two genuine generic references
must still be rejected when the current contract cannot establish unique
ownership. The two retained models reproduce acceptance without hints and
refusal with hints on the initial core. The producer itself needs no change.

The accepted Clippy mapping uses the existing native rule with the explicit
filter. The narrower declared-input predicate addresses the readonly gap
demonstrated in [.270](INTEGRATION-270-ASSERTION-RECONCILIATION.md). Clippy's pinned
[mutable assertion implementation](https://github.com/rust-lang/rust-clippy/blob/3bab72760884584f001c58f05cfe63c27db5158b/clippy_lints/src/mutable_debug_assertion.rs)
and actual local counterpart runs remain available in that batch's evidence.

Pylint W1503 also requires an applicability correction. Its
[official documentation](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/redundant-unittest-assert.html)
describes constant arguments to Python `unittest` assertion methods. The pinned
[stdlib checker](https://github.com/pylint-dev/pylint/blob/d77d3778d9e1ec749d49eb53b5813a5f85024cf7/pylint/checkers/stdlib.py)
first resolves the target to `unittest.case`, then requires a Python bound method
and one of four specific method contracts. FreeBASIC does not supply that Python
framework or its runtime truthiness behavior. Arbitrary user methods with similar
names do not establish those semantics. The accepted disposition is not
applicable, with no native rule mapping. Existing native constant/failure checks
remain useful independent checks. A future configured FreeBASIC framework
policy would be a separate feature.

Evidence is under `build/backlog-20261021/stage26-assertion-mutable-inputs/`.
`release-products/` preserves the initial private build and its sixteen controls;
`ownership-products/` is the qualified installed build containing the reference-count fix.
Source preimages and failed setup evidence remain bounded and separate from the
installed .270 receipts. The first qualification runner stopped on a source-only
summary without an `operational_errors` field; its preceding twelve passed cases
and exact controller preimage were retained before the repaired runner resumed.

Current-image qualification passed thirteen cases through the normal registered
runner, then three additional maintained dialect cases and one readonly builtin
case through the same harness. The earlier case oracles were preserved exactly;
passed cases were not rerun merely to expand the manifest. All four dialects
include positive mutable and quiet readonly controls. Dynamic-string Len and
InStr, array bounds and scalar Abs also stay quiet under the filter.

The current core also passed 54 existing indirect-call cases, nine shared legacy
assertion checks, ten CLI controls, three retained ownership/refusal cases and
eight public installation checks. Strict source review covers fourteen BASIC
file paths with zero findings. The sixteen initial selection contracts are
retained on their exact initial core; its main/assertion inputs are identical
to the current build. The final source graph changes three of 647 inputs.

The first indirect-suite attempt used the workspace reference reader with a
different integer128 slot order. The retained matching reader, SHA-256
`CDBC3134055F91C2093AC3E73A32E2714B79881C0FABA42C0CA16966A8702697`,
was supplied explicitly. A later stale damage recipe changed only the first
of eight field snapshots; later healthy snapshots restored the relationship.
The repaired test damages every copy and retains the same rejection requirement.
Those incomplete suite attempts are uncredited; the final 54-case run passed.

The unchanged reader/producer pair retains its prior 468-case qualification.
Five generic restoration scenarios are reused with the exact installation
helper. Installation and inventory receipts bind actual public bytes; fresh,
stale and current reducer scenarios must preserve all 147 accepted dispositions.
The first promotion attempt stopped before mutation because a public reader
was active. Promotion succeeded through the same guard after that reader exited.

All three installed products have SHA-256
`EAB6F8C58A064644AEE6F3894F379B992547EF4757483C7603720F3608C3F100`.
The semantic compiler remains
`A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B`;
the discovery pointer remains
`6157D8441F18187A4D313FF3DEA25544D67853C7BF15630DFDF08105AFC917C3`.
The stage retains one .270 rollback core,
`installed-2026.10.270-fb_linter.exe`, SHA-256
`74E637F1A256908CACC3621FA641F1797C911E4B56F8F6EA1B9EA516A78A7172`.
Restore that image over the three product commands while preserving the
compiler. Earlier rollback cores and compiler pairs remain untouched.

Two actual core compilations were needed: the feature build, then the bounded
ownership fix exposed by qualification. Staging uses small source preimages,
native fixtures, receipts and the two private builds, without source-tree or
runtime-library copies. This batch does not establish whole-suite qualification,
native Linux execution, hosted CI or any elapsed-speed comparison. The full
remaining-entry goal stays active.

<!-- end of INTEGRATION-271-MUTABLE-ASSERTIONS.md -->
