# Union member policy probe correction, 2026-10-15

Target: clang-tidy cppcoreguidelines-pro-type-union-access.
Status: deferred, ready for implementation with existing facts. The earlier
missing-producer-fact claim is withdrawn; no public rule is implemented yet.

The [original LLVM check](https://raw.githubusercontent.com/llvm/llvm-project/main/clang-tools-extra/clang-tidy/cppcoreguidelines/ProTypeUnionAccessCheck.cpp)
is an explicit policy against union member access, not proof of a stale active
field. The inventory rationale's flow-analysis requirement is unnecessary for
an opt-in FreeBASIC analogue. Ordinary overlays must not be alleged invalid.

The native, independently accepted storage-policy probe includes:

```freebasic
Type OrdinaryValue
    integer_value As Integer
End Type
Union OuterOverlay
    nested_value As OrdinaryValue
    raw_value As Integer
End Union
Dim As OuterOverlay outer_value
outer_value.nested_value.integer_value = 1
```

The final lowered field node describes integer_value, but the native B
inventory DOES retain nested_value as an intermediate member reference.
The initial manual probe inspected the wrong guessed raw symbol ID. A fresh
independent lookup by the fixture's declaration identity, class and actual
union owner proves the original reference is present. The consumer must use
those native identities rather than relying on a guessed numeric ID.

SIZEOF can retain an unevaluated member without a final runtime field node;
macro references use native MR symbol/reference facts instead of physical B.
The bindings and macro-symbol references distinguish this domain better than
lowered field nodes. OFFSETOF's FreeBASIC macro expansion must be reviewed as
the actual expansion, not assumed to have C++ builtin-offset AST semantics.

Next consumer: inspect actual FIELD reference bindings, native union ownership
and the matching macro reference events, with fresh LOC/invocation reporting.
Check anonymous nested aggregates, pointer/WITH paths, unevaluated selections
and macro-expanded offset queries explicitly. Do not infer stale active fields,
object-read timing or paths through overlapping offsets. No compiler change
is currently demonstrated as necessary for this policy.

UNION-MEMBER-BINDINGS-PROBE01.json pins independent acceptance, the original
nested field/owner, its retained reference, macro member events and source/model
hashes. The subject was not executed. The easy worker retains this as the next
FBL-DESIGN-015 consumer after completing FBL-DESIGN-014. No flow-analysis or
compiler/reader surface is reserved.

<!-- end of UPSTREAM-UNION-MEMBER-SELECTION-PREREQUISITE.md -->
