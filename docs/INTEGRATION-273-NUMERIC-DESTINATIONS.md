<!--
Project: fb-linter numeric policies
File: INTEGRATION-273-NUMERIC-DESTINATIONS.md
Purpose: Record shared numeric destinations and native counterpart qualification.
Responsibilities: Predicate scope, real verification, source limits and rollback.
This file intentionally does NOT claim whole-backlog or elapsed-speed parity.
-->

# Numeric destinations, 2026.10.273

Ruleset .273 is installed on core
`6514490F3C8148B33CBA3A085E0F833BC2B5D9DB36CF45426FED7912EAA19E93`.
Eight actual public product controls pass, including compiler discovery, legacy
FBL420, source-only silence, lint ownership and analyzer exclusion. The compiler
and discovery pointer are unchanged; one .272 rollback core is retained.

Two upstream entries are accepted as native mappings: implicit widening of a
multiplication result and incorrect rounding. General narrowing and its alias
retain partial status with updated limits. The original 586-entry ledger now
has 130 complete and 456 open. Three real inventory reducer scenarios pass;
all original rows and unrelated reviewed dispositions are preserved.

The existing numeric visitor now shares one conversion policy across original
assignment, return, formal argument, default argument, loop, index and native
character-intrinsic inputs. Binary operators supply the compiler-selected type
of each operand. An integer comparison result does not imply that its floating
operands underwent integer conversion. Native Not supplies its actual integer
input domain. Chr, WChr and UChr have a compiler-defined ULONG code-point
contract, including their variadic inputs; arbitrary variadic procedures do not.

There is no new diagnostic ID, provider, parser, packet feature or global scratch
cache. There are still 807 IDs, split into 715 lint and 92 analyzer IDs, with 359
providers. The two changed production files are the existing numeric visitor
and the main version/explanation strings. Compiler and reader identities remain
unchanged. Formal modes use a bounded dense row index, and additional destination
receipts join the existing K pass. Destination selection is cached per model.

FBL-NUM-002 now examines the immediate input to each widening conversion. It
unwraps grouping and checked parser predecessor links but stops at explicit
casts. Searching arbitrary descendants attributed another operation to the
conversion and could revisit the same tree repeatedly. A real 192-term additive
expression, containing no multiplication, was accepted by the compiler but
rejected by installed .272 with a numeric traversal-budget error. The continued
version of that same arithmetic tree is accepted without a finding by .273.

This matches the immediate-product predicate in LLVM's pinned
[implicit widening check](https://github.com/llvm/llvm-project/blob/d9123f24a98a57362cd94ba7610920794fd47514/clang-tools-extra/clang-tidy/bugprone/ImplicitWideningOfMultiplicationResultCheck.cpp).
An inner multiplication is reviewed separately when the selected operand receipt
actually widens it. An explicit late cast acknowledges that boundary; the
separate misplaced-widening policy remains available. Known-safe constant
products remain exempt under the native precision policy. This does not promise
every clang-tidy configuration or its C/C++ fix-its.

Destination width is independent of value evaluation. The new width query
accepts the compiler's 128-bit integer destinations while keeping the existing
64-bit magnitude evaluators bounded. It neither shifts a ULongInt by 127 nor
publishes a truncated wide constant. Signed and unsigned 128-bit destinations,
including selected inner operands, are directly qualified.

Normal FreeBASIC promotes smaller integer arithmetic to its native word width.
QB intentionally preserves 16-bit arithmetic and rejects raw pointer syntax.
The tests therefore keep normal pointer/index products quiet and verify the
real QB case: a 16-bit product widened to a 32-bit Long or array index. Windows
and Linux compiler models select their own type tables. A pointer's address
width does not establish a signed conversion of its offset. A mixed-rule
control caught that incorrect inference in an intermediate private candidate;
the final implementation removes it and preserves rule-selection independence.

FBL-NUM-018 follows the actual integer conversion boundary, including named and
generic casts, implicit destinations, selected operator inputs, character
intrinsics and floating wrappers. An inner integer cast owns its own warning.
Boolean truth normalization is a separate domain and does not perform the
round-to-even operation described by this warning. Int/Fix and overloaded
addition stay outside the direct pattern. A partial macro range retains the
physical cast/addition token when that token is available.

The native policy corresponds to LLVM's pinned
[incorrect rounding predicate](https://github.com/llvm/llvm-project/blob/d9123f24a98a57362cd94ba7610920794fd47514/clang-tools-extra/clang-tidy/bugprone/IncorrectRoundingsCheck.cpp),
adapted to FreeBASIC's round-to-even conversion. Native execution already
confirmed that adding half changes `0.5` from zero to one and `2.5` from two to
three. No arithmetic rewrite or C/C++ rounding-library recommendation is made.

The ordinary registered suite passes 32 cases and 149 exact findings. Its original
eight cases and 60 findings are unchanged. Additional cases cover operator
domains, floating wrappers, overload exclusion, defaults, loop boundaries,
character intrinsics, arrays, pointer indexes, includes, nested macros,
suppression, both target models, QB, unsigned-offset rule independence, deep
arithmetic and six Unicode source encodings. Expected columns use UTF-16 units
after a CJK and supplementary-character prefix.

The existing 27-case numeric semantics suite also passes on the same final core.
Twelve additional controls pass: retained text and binary input, a healthy empty
model, eight individually unavailable capability refusals with accepted models,
and no automatic rewrite. The unchanged reader's 468-case proof and the normal
promotion helper's five restoration controls are reused by exact identity.

Strict source review finds no production-code issues. One FBL004 portability
advisory is retained in the deliberately unmarked UTF-8 fixture. Its source
encoding is the test input; replacing it with a BOM would remove that case.
The fixture generator now decodes its UTF-8 input explicitly instead of using
the Windows locale. The failed generated inputs and unchanged column oracles
are retained as setup evidence.

The broader numeric policy suite's existing missing FBL-NUM-022/028 sites remain
a separate limit. General narrowing is still partial: ordinary conversion
domains are bounded to 64 bits, and the compiler deliberately withholds exact
128-bit constant values from the existing 64-bit wire kinds. This batch does not
change that compiler/reader contract, complete misplaced widening, claim native
Linux execution, qualify the whole registered test graph, or compare elapsed
speed with clang-tidy or Clang Static Analyzer.

Evidence and source preimages are under
`build/backlog-20261021/stage28-operator-rounding/`. Three private builds are
distinguished by exact identity. The first exposed a macro anchor issue; the
second passed its 17 cases before the mixed-rule control exposed the inferred
offset conversion. Only the final core was promoted.

<!-- end of INTEGRATION-273-NUMERIC-DESTINATIONS.md -->
