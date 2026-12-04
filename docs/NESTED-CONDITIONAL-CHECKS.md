<!--
    Project: fb-linter conditional-expression policies
    File: NESTED-CONDITIONAL-CHECKS.md
    Purpose: Describe compiler-backed advice for direct IIf nesting.
    Responsibilities: Selection, accepted evidence, exclusions and evaluation.
    This file intentionally does NOT recommend eager evaluation or automatic edits.
-->
# Direct nested conditional operands

`FBL-STYLE-010` is enabled by the style profile or explicit selection. It reports
an accepted `IIf` used directly as the condition, true arm or false arm of another
`IIf`, including parentheses and compiler-confirmed casts around that operand.
Portable and strict profiles do not enable it implicitly.

```freebasic
result = IIf(ready, IIf(enabled, 2, 3), 4)
```

The diagnostic identifies the nested expression and its argument role. A binary
expression such as `IIf(enabled, 2, 3) + 1`, an ordinary call around the inner
expression, or two sibling `IIf` expressions does not meet this policy.

```powershell
C:\fblint\fb_linter.exe --no-config --require-semantic --select FBL-STYLE-010 program.bas
```

## Evidence and source ownership

Schema 27 does not export an `EX` operand tree for `IIf`. The compiler does emit
complete argument observations before the containing result, even when constant
folding discards one arm. The existing conditional model combines that accepted
postorder with physical `LOC` intervals to recover the three argument roles.
Source files must still match their compiler-recorded digest. All six supported
source encodings use the compiler's byte and UTF-16 coordinate mappings.

The builtin head is checked only at that accepted expression's location. A bound
ordinary callable with the same spelling is excluded. In QB the actual spelling
is `__IIf`. This is not a search for nested words, commas or parentheses in a
source line, and it does not substitute a second expression parser.

Explicit grouping and casts follow the compiler's `EX` child identities. Folded
conversion intrinsics such as `CInt` and `CSign` instead use the compiler's
`convert-to-*` builtin receipt and complete argument observations. Ownership,
source occurrence and span containment must agree at every wrapper. Ordinary
calls, overloaded operations and unrelated builtins are not cast evidence.

Proved macro expansions use the existing compiler replay pipeline. When an
expanded expression lacks a physical inner site, the message explicitly anchors
it to its owning source statement. It never invents an inner column. Explicit
selection with required but incomplete compiler facts fails analysis before
publishing a partly analysed set. Compiler-less input stays quiet.

## Evaluation and upstream scope

Advice must retain one condition evaluation, lazy selection of the result arm,
the chosen conversions and temporary lifetimes. Hoisting both arms into eager
assignments can change effects, exceptions and cleanup. No automatic rewrite is
offered.

The useful FreeBASIC analogue of clang-tidy's
[avoid-nested-conditional-operator](https://clang.llvm.org/extra/clang-tidy/checks/readability/avoid-nested-conditional-operator.html)
is a readability policy, not a claim that nested conditionals are incorrect.
Unlike the C++ matcher, this consumer can report each directly nested arm and
can inspect compiler-proved expansions with honest source anchors.

The regression runner covers exact condition/arm sites, folded and default
expressions, continuations, included files, aliases, QB, six encodings, renamed
bindings, suppression and damaged transports. A native fixture independently
checks that only the selected arm runs. Windows execution and Linux frontend
models are distinct coverage claims; this does not claim Linux native execution.

<!-- end of NESTED-CONDITIONAL-CHECKS.md -->
