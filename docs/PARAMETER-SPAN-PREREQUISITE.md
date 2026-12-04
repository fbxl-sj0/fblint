<!--
    Project: fb-linter upstream audit
    File: PARAMETER-SPAN-PREREQUISITE.md
    Purpose: Record the compiler prerequisite implemented for formal-span advice.
    Responsibilities: Existing ownership, minimal extension and required controls.
    This file intentionally does NOT replace the compiler's parameter grammar.
-->
# Complete formal parameter spans

Rubberduck MultilineParameter checks the physical start and end of one formal,
not whether the containing parameter list occupies several lines.

The previous compiler emitted DCL parameter-prototype and parameter-definition
occurrences in hParamDecl, but their range was the bound name's range. That is
not evidence about BYVAL/BYREF, an AS clause, a descriptor or a default expression
continued onto another line. Keep those existing name ranges unchanged.

cParameters now brackets each actual hParamDecl call. It captures the current
token's location before that call and the last consumed token after success. Its
nonphysical-token counters can distinguish a wholly physical formal from a
macro-generated or partly expanded declaration. The receiver added before the
loop is not a written formal and must not acquire a fabricated range.

The implemented extension adds a separate LOC declaration observation with role
`formal`, joined to the exact DCL occurrence. Older schema-27 consumers retain
the existing `range` observation. A parameter-export wrapper returns the exact
occurrence ID without a hidden global last-declaration variable. Unnamed
prototypes and varargs have explicit nameless occurrences, not an assumed
physical identifier. Full models advertise `formal-parameter-spans` capability
and a physical/generated kind per written formal. Generated formals do not
acquire editable full ranges. No comma split or second parameter parser is used.

Required controls include one-line formals in a multiline list, one actual
continued formal, descriptors, nested default-expression commas, unnamed and
variadic prototypes, methods, prototype/body renamings, macros, all dialects
that accept each form, six encodings, included source and malformed ownership.
Missing older facts remain unknown; explicit selection must not publish a
partially analysed set as a complete result.

The installed .060 release implements this prerequisite and `FBL-STYLE-011`;
its pinned qualification and installation receipt record the accepted bytes. See
[the formal parameter policy](FORMAL-PARAMETER-CHECKS.md) for the wire receipts,
source validation and compatibility boundaries. Compiler changes are needed
for this new policy, not for the preceding nested-IIf check.

<!-- end of PARAMETER-SPAN-PREREQUISITE.md -->
