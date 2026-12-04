' Project: fb-linter upstream audit
' File: test_unused_rounding_macro_payloads.bas
' Purpose: Verify written numeric payloads through definitions and arguments.
' Responsibilities: Whole/fractional transport, nesting, paste and boundary sites.
' This file intentionally does NOT execute fixture bodies or rewrite macro text.
#lang "fb"

Extern "C"
    Declare Function floorf(ByVal Value As Single) As Single
    Declare Function roundf(ByVal Value As Single) As Single
End Extern

Print Int(2.0) ' ROUND: Int
' Warning 8 is intentional. Expanded clipped text is not the original spelling.
#define ROUND_LONG_FRACTION 0.0000000000000000000000000000000000000000000000000000000000000000000000100000001e71F
Print floorf(ROUND_LONG_FRACTION)

' A complete transported payload can be longer than, or equal to, the clipped
' canonical buffer. Its provenance, not its length, establishes the input.
#define ROUND_LONG_WHOLE 2.00000000000000000000000000000000000000000000000000000000000000000000000000000000F
#define ROUND_BOUNDARY .00000000000000000000000000000000000000000000000000000000000000
#define ROUND_ALIAS ROUND_LONG_WHOLE
#define ROUND_PASS(Value) Value
#define ROUND_NEST(Value) ROUND_PASS(Value)
#define ROUND_GROUP(Value) (Value)
Print floorf(ROUND_LONG_WHOLE) ' ROUND: floorf
Print Int(ROUND_BOUNDARY) ' ROUND: Int
Print floorf(ROUND_ALIAS) ' ROUND: floorf
Print floorf(ROUND_PASS(2.0F)) ' ROUND: floorf
Print floorf(ROUND_NEST(ROUND_LONG_WHOLE)) ' ROUND: floorf
Print floorf(ROUND_GROUP(2.0F)) ' ROUND: floorf
Print floorf(ROUND_NEST(ROUND_LONG_FRACTION))
Print floorf(ROUND_PASS(1.00000001F))

' Independent operations retain both findings at their common invocation.
#define ROUND_PAIR(Value) floorf(Value), roundf(Value)
Print ROUND_PAIR(2.0F) ' ROUND: ROUND_PAIR,ROUND_PAIR
#define ROUND_JOIN(LeftToken,RightToken) LeftToken##RightToken
Print floorf(ROUND_JOIN(2,.0F)) ' ROUND: floorf

' end of test_unused_rounding_macro_payloads.bas
