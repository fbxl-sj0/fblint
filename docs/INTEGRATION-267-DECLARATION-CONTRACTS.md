<!--
Project: fb-linter upstream coverage
File: INTEGRATION-267-DECLARATION-CONTRACTS.md
Purpose: Record declaration policies, compiler observations and qualification limits.
Responsibilities: Product ownership, current evidence and honest remaining scope.
This file intentionally does NOT award uninstalled coverage or claim Clang speed parity.
-->

# Declaration contracts, 2026.10.267

Installed .267 passes qualification and installed discovery controls. There are
123 of the original 586 entries complete, with 463 still open. This batch
closes four entries; Pylint W0102 remains partial and open. The full goal
remains active.

| Upstream entry | Native rule | Owner | Accepted disposition |
| --- | --- | --- | --- |
| clang-tidy bugprone-signed-char-misuse | FBL-NUM-053 | lint | mapped |
| clang-tidy cert-str34-c | FBL-NUM-053 | lint | mapped alias |
| clang-tidy misc-misplaced-const | FBL-PTR-049 | lint | mapped |
| Clippy misnamed_getters | FBL-RET-013 | lint | mapped |
| Pylint W0102 | FBL-API-046 | analyzer | partial |

All four providers require explicit selection and accepted compiler facts. They
offer diagnostic advice without automatic rewrites. The private default rule's
API-040 identifier was already occupied; API-046 preserves the existing checker.
The getter consumer had drifted from its latest readiness record. It was
reconstructed against intact receiver inputs and independently requalified.

NUM-053 follows original Byte operands in integer assignments, initialization,
Byte/UByte equality and array, pointer and string indices. It preserves exact
typedef exclusions, known nonnegative/bounded constants, one immediate widening
cast and grouping. Both 128-bit integer types and generic CAST are included.
Numeric Byte use can be intentional. Comparison checks can be disabled.

PTR-049 distinguishes Const on a selected pointer typedef from Const on its
immediate pointee, using actual declaration occurrences. RET-013 follows the
upstream trivial-body predicate: an instance Function or getter Property with
no explicit parameters, one result statement and a different same-typed field
whose name matches the getter. Actual receivers, inherited fields, member
hiding, address/ByRef forms and physical/macro header sites are preserved.

API-046 propagates persistent default aliases and mutation effects through
selected direct calls. It belongs to the analyzer. FreeBASIC evaluates default
expressions per call; Python's declaration-time mutable allocation differs.
Unknown returned/escaped aliases and indirect/virtual effects remain outside
this proof. Ruff B006 and previously mapped property results receive no credit.

The compiler adds selected typedefs, exact alias declaration sites, original
string subscripts and actual record receivers across twelve bounded units.
Receiver datatypes use the existing selectable semantic ABI. Receiver capture
respects the ordinary expression-range gate. Generic CONV nodes have a built-in
cast concept without reading their raw union as an operator. DIM and VAR retain
wide scalar initializer inputs. Runtime libraries are unchanged.

Three reader leaves share guarded type-only acceptance for stable integer128
and uinteger128 receipts. The integer-domain query returns unknown for valid
wide types. Its 64-bit value carrier remains unchanged; wide values are not
truncated into apparently precise bounds.

The maintained suite has twelve cases over eight fixtures, including both GCC
and gas64 wide-cast modes. It preserves 100 distinct authored locations and
108 expected findings across those modes, engine isolation, source-only silence
and explicit activation. Eight healthy/stale quiet-path controls pass. Original
producer controls pass twenty cases; the maintained compiler regression passes
GCC, Clang and gas64 emission parity with native/stable ABI checks. Nine damaged
and genuine wide-type contracts pass. Final product replays and affected suites
are recorded under `build/backlog-20261021/stage22-declaration-contracts`.

Fifteen original policy groups pass 131 controls. Twelve affected product suites
and the final producer's native 468-case reader pass. Strict source review
passes all 41 changed BASIC files. Five paired promotion/restoration scenarios
and 39 installed discovery/ownership controls pass, preserving 108 findings.
The graph contains 642 source inputs, 804 diagnostic IDs (712 lint, 92 analyzer),
356 providers (301 lint, 51 analyzer, four shared) and 236 suite registrations.

The numeric suite had an obsolete unavailable-model expectation. Eight
baseline controls prove identical .266 and .267 behavior: optional semantics
stay quiet, a required failed model reports an operational failure, and a
required standalone header is rejected before compilation. The maintained
suite now tests both modes and passes 27 cases. Failed preliminary attempts
are excluded from the aggregate qualification.

Core SHA256: `640E6F45C1A2BC6789DBB06222CC9A66E3D05FB5869E3E3DDFCBE807F73D2916`.
Producer SHA256: `4A9238FDB96C5E5F7FF54F698F64DD5A8C24660C538A9A7CEF15AE93DF413313`.
The discovery pointer is unchanged. One .266 core and its paired producer
are retained for rollback. `rule-qualification.json`, `installation.json`,
`installed-controls.json`, `inventory-acceptance.json`,
`inventory-reducer-controls.json` and `final-audit.json` record the checkpoint.

Qualification and installation remain separate. Complete hosted CI, the whole
registered suite, native Linux execution, general 128-bit value analysis and
elapsed-speed parity with Clang tools are not claimed. Intermediate product
executables were retired with an exact inventory of 254,353,011 logical bytes;
bounded source preimages and qualification receipts remain available.

The retained primary predicates are the
[signed-char checker](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/bugprone/SignedCharMisuseCheck.cpp),
[Const checker](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/misc/MisplacedConstCheck.cpp),
[Clippy getter checker](https://github.com/rust-lang/rust-clippy/blob/f4260efeb5c06779a086e3d27b7cd3c6f1187ae2/clippy_lints/src/functions/misnamed_getters.rs)
and [Pylint default checker](https://github.com/pylint-dev/pylint/blob/8c7809729ade859eec77b75356ebb9ab95ca9c83/pylint/checkers/base/basic_checker.py).

<!-- end of INTEGRATION-267-DECLARATION-CONTRACTS.md -->
