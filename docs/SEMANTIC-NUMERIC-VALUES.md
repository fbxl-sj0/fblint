# Native numeric value queries

File: SEMANTIC-NUMERIC-VALUES.md

`src/fb_linter_semantic_numeric_values.bi` shares canonical scalar comparisons
between the identity, erasing and unit-remainder policies. It does not parse BASIC literals
or calculate target-sized values in the host's Integer type.

SemanticIntegralValueIs requires a live, native integral AST CONST and a
retained C payload. Signed and unsigned canonical text can then be compared
without converting unsigned maximum or signed minimum into a host accumulator.
Stale handles, pointers, floating values, variables and missing values do not
satisfy the query. SemanticNumericSelectionConsistent checks live original and
selected snapshots; unchanged types with retained values must agree exactly.
Type-changing conversions remain the compiler's responsibility.

SemanticNumericOperandsCovered describes the producer's primitive-input
scope. Missing snapshots for enum or UDT conversions are unsupported coverage,
not malformed primitive evidence. Identity and erasing previously confused
those cases and could reject a valid root; the .113 controls cover the repair.
User operators and nominal arithmetic remain outside these scalar policies.

SemanticNumericBuiltinResult also recognizes native Win32 LongInt division
and remainder lowering. A typed binary EX owns the operation even when its
result is an RTL CALL with no E operator concept. Ordinary source calls have
no such EX. The consumer still requires complete selected operand receipts,
so removing all four K properties cannot silently turn a damaged helper call
into an unsupported case.

SemanticIntegralSigned reads the module's Y signedness. SemanticIntegralMinimum
returns canonical endpoints for the selected one-, two-, four- or eight-byte
signed type. Neither query uses the host width, Abs or a full-width shift.

The schema reader now rejects an original or selected numeric AST CONST that
lacks its C payload. Float constants require the native float64-bits kind.
This validation precedes publication and is shared by every selected-numeric
consumer, rather than treating damaged constants as unknown runtime values.
Integral payload kinds must now agree with the target Y signedness too.

Known value is not removable evaluation. FBL-NUM-028 additionally requires
[constant-only original evaluation](SEMANTIC-CONSTANT-CONTEXT.md), exact type
preservation and [reference-copy guards](SEMANTIC-VALUE-CONTEXT.md) before
claiming an identity. FBL-NUM-031 reports an erased integral value without
claiming either operand can be dropped. Its advice retains calls, storage
reads, conversions, reference temporaries and possible division faults.
Neither policy rewrites source.

FBL-NUM-033 uses the same original/selected value checks for integral Mod.
Floating originals can convert to a selected integral unit. Positive one
returns zero; selected signed negative one also retains the signed-minimum
qualification. A known nonminimum numerator or a genuinely narrower integer
input can exclude that boundary. Unknown floating conversions and equal-width
unsigned inputs cannot. Compound updates retain destination evaluation and
conversion; reference results retain their temporaries. No source edit is made.

These consumers use the same bounded decoded-origin staging pass. A reporting
failure publishes no findings from that pass, physical operators are verified
against fresh source, and generated operators use verified invocation anchors.
Unit-remainder staging merges operations at one invocation anchor and keeps
the strongest signed-boundary qualification regardless of operation order.

FBL-NUM-037 now uses original EX cast operands and the separate
SemanticValueCastPreservesStorage query. Exact scalar, same-enum and pointer
casts require full native type identity and retained class, symbol and values.
Equal-width or differently typed literal conversions are not identities.
Scalar type queries and initializers do not need an emitted runtime node;
the cast proof neither drops evaluation nor infers dead code. Original node
roots additionally require genuine same-module H ownership before publication.
Typed-literal replacements and general nominal/alias-intent casting policies
remain open. See [the .114 scope](UPSTREAM-AUDIT-114-NATIVE-CASTS.md).

The integer domain kernel adds checked inclusive interval unions, full-width
endpoints and modular projection through selected target signedness. It keeps
gaps introduced by signed-to-unsigned widening and marks an oversized arbitrary
union as a sound inexact superset. Native wrappers validate target storage,
constant payloads and original/selected conversion agreement before proof.
FBL-NUM-020 and opt-in FBL-NUM-043 consume these facts for independent boundary
and explicit-upcast propositions. They retain evaluation and never rewrite a
comparison. Folded results must agree with the operand proof. Multiple genuine
macro comparisons at one invocation are aggregated without assigning one truth
to the whole macro. See [the .115 scope](UPSTREAM-AUDIT-115-INTEGRAL-DOMAINS.md).

<!-- end of SEMANTIC-NUMERIC-VALUES.md -->
