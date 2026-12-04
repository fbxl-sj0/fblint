<!--
    Project: fb-linter upstream audit
    File: UPSTREAM-MATH-GROUPING.md
    Purpose: Record native arithmetic-grouping policy and qualification limits.
    Responsibilities: Original predicates, native extensions and exact evidence.
    This file intentionally does NOT approve an installation or combined release.
-->

# Arithmetic grouping, checkpoint .198

FBL-STYLE-012 implements the useful FreeBASIC behavior of clang-tidy
`readability-math-missing-parentheses`. It is independently selectable, or
enabled by the style profile, with warning severity. No parenthesis insertion
or evaluation-changing rewrite is offered.

The primary reference is the pinned
[LLVM checker](https://github.com/llvm/llvm-project/blob/61ccfbfca52d078e1aa92f0d53ea6b3eee7dee59/clang-tools-extra/clang-tidy/readability/MathMissingParenthesesCheck.cpp)
and its
[original controls](https://github.com/llvm/llvm-project/blob/61ccfbfca52d078e1aa92f0d53ea6b3eee7dee59/clang-tools-extra/test/clang-tidy/checkers/readability/math-missing-parentheses.cpp).
Those include folded constants, calls, member access, nested grouping,
comparison/assignment parents and macro-generated operators or arguments.
The native implementation uses original compiler relationships, not the
reference language's precedence table or physical-line approximations.

## Native policy

Each original binary parent/child edge is checked when both operators belong
to different arithmetic or bit-combining binding tiers. FBC's grammar defines
those tiers: power; multiplication/division; integer division; Mod; shifts;
addition/subtraction; And; Or; and the shared Xor/Eqv/Imp tier. Shifts therefore
bind above addition, unlike C. Same-tier chains stay quiet.

Explicit parentheses and casts break the direct edge. Their inner expressions
still receive independent review, so enclosing a complete expression does not
hide a missing inner group. Comparisons, short-circuit operations, string
concatenation syntax, calls and unary operations are boundaries, not invented
arithmetic relationships. Accepted folded, floating, Boolean, enum, pointer,
member/index, unevaluated and overloaded inputs retain their original syntax.
The policy does not infer purity, constant results or legal evaluation removal.

Complete source-assignment receipts identify manufactured compound parents
without excluding mixed operations inside their RHS. Original operator
locations anchor physical advice. Macro operators, arguments, nested calls,
multiline definitions and active preprocessor evaluations use independently
verified physical invocation names. Expansion bytes are never claimed as
editable caller source. Inactive source, strings and comments do not supply
compiler operator edges.

The implementation stages every site before publication. It reuses bounded
receipt traversal, source verification, decoding, macro ancestry and central
suppression/reporting helpers. Missing facts, stale source or exceeded limits
refuse atomically rather than publishing part of a root. No compiler source
was changed or rebuilt; the qualified .196 producer supplies these facts.

## Qualification

The whole inventory target is qualified and mapped. The shared count
decreases from 632 to 631 open; the separately completed .191 target is not
credited to this batch. BUILD02, 31 focused controls, nine edge controls,
product CLI, six-file lint and all 34 construct cases pass. Fresh, stale and
already-mapped reducer controls preserve the mapping on inventory refresh.

The BUILD02 private image is
`3731E7D670C216ECBBE129E87FE7270F2C19EAB4C6439B22BE5D304EBCDA04D2`.
`UPSTREAM-AUDIT-MATH-GROUPING-198-QUALIFICATION.json` joins its actual
source-read boundary with focused, edge, CLI, lint and construct evidence.
Later changes to the separately reserved pointer-subtraction module are
recorded outside that frozen image's qualification, not overwritten. The
float-literal worker subsequently updated shared main, contracts and catalog
files. Their tested whole-file hashes remain in the original build/support
receipts. Exact grouping-owned include, dispatch, selection, activation,
source-cache, category, explanation and catalog hooks are verified in the
newer source. The grouping module and direct owned dependencies retain their
tested hashes. This does not qualify the newer combined source or image.

Four independently read frontend models cover Win32/GCC, Win64/GCC,
Linux/GCC and Win64/GAS64, each with 242 exact sites and full/off generated
byte equality. All 170 cross-tier operator orderings participate, alongside
340 grouped negatives, 26 same-tier controls and 28 compound controls.
The native Windows control executes all 170 orderings and their correctly
grouped counterparts with zero differences and exit zero.

The 31 completed focused controls include nine damaged/stale/reduced-model refusals,
six encodings, physical includes, logical remapping, profile/selection gates,
real suppression, selected fix source-preservation and ordered jobs 1/4 output.
The fix control leaves an unrelated trailing-space fixture annotation intact:
selecting this non-fixing rule cannot authorize unrelated trimming.
Three neighboring policies are compared directly with the preserved .196
image: precedence, assignment/unary spacing and binary/unary spacing retain
all 122, 28 and 22 respective findings with identical ordered records.
Six additional controls cover FB/FBLite/QB and exact columns after multibyte
and supplementary Unicode characters in three encodings. QB uses `__Shl`.
Three further independently read Win32, Win64 and Linux pointer-arithmetic
models check both pointer-plus-product and product-plus-pointer relationships
against grouped quiet controls. Full/off generated output is byte-equal.
Core CLI and the full 34-case construct suite pass in separate completed runs.

The first full controller timed out after 120 seconds on the dense all-rules
default-profile input. A bounded comparison then supplies one identical
independently read model to the preserved .196 image and the .198 image.
Both time out after 30 seconds while loading the semantic model, before
context-rule dispatch. Logs and image hashes are retained in
`UPSTREAM-AUDIT-MATH-GROUPING-198-DEFAULT-DIAGNOSTIC.json`; this dense whole
profile has not passed. Default/style activation is separately qualified on
a six-line arithmetic/shift/bit-combining input with zero/three grouping
findings respectively. All 242 sites, operator orderings and broader contexts
remain in the full selected-rule qualification. No unrelated rule is disabled
to obtain an all-profile pass.

Six-file installed static lint has zero errors and 94 reviewed advisories.
The new grouping module itself has no findings. The fixture's ungrouped
operator macros are intentional original-source controls; its trailing marker
space is covered by restricted fix preservation. Remaining findings concern
existing shared naming, indentation, size and branch guidance, plus an
unchanged sensitive-text approximation in a shared explanation. This is not
a warning-free source-review claim.

Installed tools, prior qualified images and the compact migration recovery
archive remain unchanged. Owned models, native programs and generated linter
C are removed. C:\fblint is the sole working tree and the retired E tree is
absent. Linux proof is frontend/emission only; no native Linux execution,
whole-tree, combined-release or installation qualification is claimed.

<!-- end of UPSTREAM-MATH-GROUPING.md -->
