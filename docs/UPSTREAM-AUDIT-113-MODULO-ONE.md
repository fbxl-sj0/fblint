# Native unit-remainder audit

File: UPSTREAM-AUDIT-113-MODULO-ONE.md

The .113 candidate moves FBL-NUM-033 from physical source-range queries to
validated original and selected native operands. Its useful FreeBASIC scope
is built-in primitive integral remainder. It is not a claim about overloaded
operators, nominal conversions without numeric receipts, pointers or Rust's
panic behavior.

The upstream proposition is a remainder with a compiler-valued unit divisor.
The [Clippy implementation](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/operators/modulo_one.rs)
distinguishes positive one and signed negative one. FreeBASIC additionally
needs conversion, target-width and compound-update controls.

## Implemented behavior

The compiler decides the divisor after promotion and floating conversion.
Named, folded, radix and converted unit constants are supported. A runtime
variable initialized to one, an unknown call result and a converted nonunit
constant are not unit evidence. Unsigned maximum is not signed negative one.

Positive unit Mod returns zero. Selected signed negative one retains possible
signed-minimum overflow. Known nonminimum constants and narrower integral
inputs exclude that boundary; floating and equal-width unsigned conversions
do not. Canonical native endpoints avoid host arithmetic and Abs overflow.
Win32 LongInt RTL helper lowering retains its original binary EX ownership.

Both positive and negative compound updates use the compiler's actual arithmetic
result and selected operands before assignment conversion. Field, indexed,
dereferenced and reference-returning destinations are supported. Evaluation,
conversions, calls and ByRef temporaries are retained. There is no automatic fix.

Fresh decoded source verifies physical operators. Generated operators report
verified macro invocation anchors. Several operators at an anchor merge into
one warning with the strongest boundary qualification. Includes, independent
roots, continuations, physical #line origins, six encodings and suppressions
share the existing atomic reporting infrastructure.

Explicit selection or required semantics refuses unavailable capabilities.
Optional defaults skip older producers without lexical fallback. The old
schema-20 and literal-only NUM-033 publishers are retired; independent division,
timing-review and For-step policies remain unchanged.

## Shared provider repairs

Valid enum and UDT-conversion source no longer fails the primitive numeric
passes merely because the producer does not export selected numeric snapshots
for nominal inputs. Such operations remain unsupported, not invented facts.
Missing snapshots for covered primitive operations still refuse the pass.

Native helper-call results keep their built-in source ownership without using
function names as evidence. Numeric CONST payload kinds must agree with their
module's target signedness. These changes serve identity and erasing as well
as unit remainder and have separate regression controls.

## Verification and limits

The fixed-image qualification records the actual gates and hashes. The policy
matrix contains 21 native cases. The product suite contains 62 cases, including
12 damaged models and nominal-provider regressions. API guards cover invalid
and stale handles, reset, native endpoints and zero/negative/minimum budgets.
The Windows executable performs 85 defined checks with three observed calls,
compound updates and reference-copy controls. Signed minimum Mod negative one
is deliberately not executed.

The arithmetic regression suite independently checks exact sites and all
unrelated policies. Identity, erasing, rounding and affected compatibility
suites must pass against the same candidate before a closure is recorded.
No FBC rebuild, shared installation, full aggregate rerun or native Linux
execution is claimed. Linux here means native frontend/model qualification.

<!-- end of UPSTREAM-AUDIT-113-MODULO-ONE.md -->
