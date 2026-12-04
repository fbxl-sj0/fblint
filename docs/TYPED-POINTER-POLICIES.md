# Typed pointer policies

These checks use the compiler's accepted original expressions, types,
canonical declarations, statement ownership and physical source origins.
Neither check infers types from names or repairs pointers automatically.

## Boolean pointer guards: FBL-BOOL-037

A bare `BOOLEAN PTR` in an `IF` condition tests its address, not the pointed
Boolean. The check visits parenthesized and short-circuit `AndAlso`/`OrElse`
inputs, including `ElseIf` and original `IIf` conditions. Nested logical inputs
inside a comparison, negation, cast or call retain their Boolean context;
computed pointer arithmetic does not create a bare-reference conversion.
Explicit pointer comparisons and casts, non-Boolean pointers,
pointer-to-pointer values, calls and macro-origin guards are outside this
implicit-reference case. FreeBASIC does not accept C++'s `!pointer` spelling;
an explicit negated presence comparison remains quiet.

A dereference, subscript, call argument or `Delete` using the same canonical
pointer declaration anywhere in that IF is treated as an intentional guard.
This includes later arms and nested statements. An earlier arm cannot excuse
a later `ElseIf` predicate. Member uses match the actual member declaration,
as in the upstream design, rather than guessing receiver identity.

The advice asks the developer to choose an explicit presence test or review
a guarded dereference. Automatically inserting `*` could dereference NULL
and is not a safe FreeBASIC fix.

## Polymorphic strides: FBL-PTR-036

Built-in addition, subtraction, compound assignment, pointer difference and
subscripts on a pointer to a virtual UDT deserve review: the static element
size can differ from the actual derived-object size. Native vtable metadata
establishes polymorphism, including inherited methods. The two compiler RTTI
header entries do not establish a virtual method. Ordinary UDTs without a
vtable extension remain quiet. A table identity without its element receipt
is incomplete evidence and refuses the analysis.

Zero offsets are not exempted by the upstream policy. Pointer differences
are included even though the original expression has an integer result.
Overloaded and unevaluated operations are excluded. This is risk advice, not
proof of a different dynamic type, allocation extent or actual undefined
behavior. FreeBASIC has no final-class modifier or `++`/`--` expression syntax.

`ignore-inherited-virtual-functions` defaults to false. With true, a type
must declare a source virtual member itself, including a local override, or
remain abstract. The compiler's UDT snapshot supplies the unresolved abstract
slot count, including inherited methods and implemented overrides.
This is the useful FreeBASIC adaptation of the upstream option; it does not
pretend FreeBASIC records C++'s distinct virtual-as-written syntax. Configuration,
`--ignore-inherited-virtual-functions` and its `--no-` form are supported.

The CERT alias uses this same diagnostic, not a second duplicate warning.

## Publication and reference boundary

Every input file digest is checked before publication, even with zero findings.
Every pending finding must have a bounded compiler-owned physical range.
Incomplete IF closure, missing required capabilities, damaged transport or
unavailable native origins refuse the transaction without partial findings.
The analysis has a fixed work budget and holds no state across worker lanes.

Official designs reviewed for the whole target boundaries:

- [Boolean pointer conversion source](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/bugprone/BoolPointerImplicitConversionCheck.cpp)
- [Polymorphic pointer arithmetic source](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/bugprone/PointerArithmeticOnPolymorphicObjectCheck.cpp)
- [CERT alias documentation](https://clang.llvm.org/extra/clang-tidy/checks/cert/ctr56-cpp.html)

Qualification is recorded separately. A compiler frontend targeting Linux
is not native Linux execution, and candidate qualification is not installation.

<!-- end of TYPED-POINTER-POLICIES.md -->
