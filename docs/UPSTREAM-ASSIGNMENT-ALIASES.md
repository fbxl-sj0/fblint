<!--
    Project: fb-linter
    File: UPSTREAM-ASSIGNMENT-ALIASES.md
    Purpose: Record the independently reviewed upstream assignment mappings.
    Responsibilities: Behavior differences, compiler evidence and qualification limits.
    This file intentionally does NOT authorize automatic program rewrites.
-->

# Upstream assignment policies

Checkpoint .182 reviews the remaining Pylint and Ruff entries against their
actual implementations, not just similar diagnostic names. The older
numeric-only inventory rationales predate the .171/.172 implementation
expansions. Initial broad qualification reused the source-read-qualified .180
image. The independent BOM controls then found a missing original string fact,
so the final qualification uses separate private compiler and linter images.

| Upstream entry | FreeBASIC policy | Relevant upstream behavior |
| --- | --- | --- |
| Pylint R1712 | FBL-ASSIGN-002 | Three adjacent simple variable assignments complete a rotation through a temporary. |
| Ruff PLR1712 | FBL-ASSIGN-002 | Ordinary or annotated simple assignments; another read or external binding of the temporary prevents the suggestion. |
| Pylint R6104 | FBL-ASSIGN-003 | Repeated name, attribute or subscript in a binary assignment; direct calls are excluded, and reversed operands need a commutative operator with inferred integral input. |
| Ruff PLR6104 | FBL-ASSIGN-003 | Structurally equal repeated target; reversed operands require a commutative operator and a numeric/Boolean literal. Its edit is explicitly unsafe. |

## FreeBASIC applicability

FreeBASIC SWAP replaces tuple assignment, but its native storage and lifetime
rules matter. The exchange policy covers compatible numeric, Boolean, enum,
pointer, dynamic/fixed/narrow/wide string and plain-record storage, including
fields, bitfields and fixed/dynamic array elements. Integral temporary widening
is permitted only when every original value bit survives. Equal fixed-buffer
capacities remain necessary. Native constructor/destructor/custom-assignment
records, visible or escaping temporaries, changed address inputs, incompatible
widths and control-flow boundaries stay quiet. Original compiler bindings,
private storage trees, statement adjacency and complete reference counts prove
the exchange. XOR exchange is an additional useful FreeBASIC case.

The compound-assignment policy covers every built-in arithmetic, bitwise,
shift, power, string-concatenation and lazy logical self operator available to
FreeBASIC. Native receiver/index/pointer identity distinguishes two fields
with the same member name. Implicit promotions and original grouping retain
their compiler meaning; written casts remain barriers. String + and & forms
are covered for dynamic STRING/USTRING and fixed STRING/ZSTRING/WSTRING.
Pointer self-add/subtract must use a compatible element count. Reversed
noncommutative, string, lazy and payload-sensitive floating operands are not
treated as interchangeable. A finite numeric literal that the compiler already
canonicalizes is distinct from reversing two floating variables.

Unknown calls, effectful address expressions, overloaded/self operators,
multiple target occurrences and missing original evidence are not made into
safe rewrite claims. Python matrix multiplication and mutable-container
identity have no direct built-in FreeBASIC equivalent. Typed compiler facts
allow additional proven FreeBASIC cases beyond the upstream syntax predicates.
The advice remains non-writing, including with --fix.

## Original string inputs

In a BOM source, even an ASCII string literal has wide backing storage.
Concatenating that literal with a narrow string can lower to an RTL call before
the assignment observer runs. The older assignment forest correctly marks that
call opaque, but then loses the proof for an otherwise ordinary self-update.

Additive compiler capability 107, original-string-storage-trees, retains the
two original typed inputs of built-in + and & expressions. The observation
uses the same bounded 64 MiB pool as logical and comparison inputs, not cloned
or retained ASTs. Nonpointer native string types qualify; user-record conversions
and overloads do not silently enter that domain. Both readers verify the EX
owner, input types, roots, complete tree coverage and capability availability.
The assignment consumer follows nested original string inputs while preserving
receiver identity, literal storage, casts and evaluation order. Calls without
an original native string receipt remain opaque.

Logical and comparison wire records retain their existing meanings. String
forests use separate K property names within schema 27; old readers can ignore
them, while current selected assignment rules require complete string facts.
Reduced model modes advertise the new capability as unavailable. No parser,
executable AST, runtime string operation or installed image is changed.

## Current qualification

The checkpoint re-runs the broad original suites, damaged-model controls,
independent model reading and native value/evaluation observations on the
pinned private image and producer. An additional upstream fixture checks
string + and &, finite literal versus variable floating order, different
receivers, original initialized swaps and required temporary values. BOM
encodings and one/four-job ordered output are also checked.

The initial native-swap runner used an explicit installed SDK prefix with a
different directory layout. Its two prefix arguments now use the supplied
checkout, as the existing assignment native gate already does. The actual
private producer executes both native backend probes; its linker script and
runtime archive are pinned. No installed compiler or source snapshots were
replaced to correct this harness failure.

Windows native observations and Windows/Linux frontend output are separate
proofs. Neither native Linux execution nor combined release qualification is
claimed. The exact counts and source hashes are in
UPSTREAM-AUDIT-ASSIGNMENT-ALIASES-182-QUALIFICATION.json.

The final gate records 34 source controls, 31 atomic operational refusals,
22 independent frontend models and full/off emission equalities, 112 independent
damaged-string models, four reduced-mode checks and 354 Windows runtime
observations. The exact private image passes core CLI. Seven reviewed FreeBASIC
files have zero lint errors and 86 standalone-context or existing architectural
advisories. One later unowned errno source edit is outside the frozen image.
The four durable catalog overrides also pass twelve in-memory reconciliation
controls; the complete inventory generator was not run. This checkpoint closes
four targets, changing the live shared backlog from 660 to 656. Two intervening
closures belong to the other worker's .179 checkpoint, not to this batch.

The first extra fixture incorrectly expected a finite literal floating addition
to stay quiet; the compiler already canonicalizes that operand order. It now
distinguishes that valid literal case from reversing two floating variables.
The new fact gate initially expected seven forests, but the authored fixture has
five string expressions with one nested concatenation, giving six forests.
These harness corrections do not weaken the implementation's quiet boundaries.

## Original references

- [Pylint R1712](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/consider-swap-variables.html)
- [Ruff PLR1712](https://docs.astral.sh/ruff/rules/swap-with-temporary-variable/)
- [Pylint R6104](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/consider-using-augmented-assign.html)
- [Ruff PLR6104](https://docs.astral.sh/ruff/rules/non-augmented-assignment/)

Ruff source was read at 874539b0b411239b07743a6bac2092e283227f02.
Pylint source and its shared helper were read at
78530ed7689b5814b4206926726b7fffd0223c75. The bounded reference receipt pins
all five exact source URLs and hashes without retaining an upstream archive.

<!-- end of UPSTREAM-ASSIGNMENT-ALIASES.md -->
