' Project: fb-linter upstream audit
' File: test_unused_rounding_complete.bas
' Purpose: Exercise complete floating input and selected C rounding contracts.
' Responsibilities: Native calls, aliases, original literal and ABI exclusions.
' This file intentionally does NOT execute intentionally mismatched C declarations.
#lang "fb"

Extern "C"
    Declare Function floor(ByVal Value As Double) As Double
    Declare Function ceil(ByVal Value As Double) As Double
    Declare Function round(ByVal Value As Double) As Double
    Declare Function trunc(ByVal Value As Double) As Double
    Declare Function floorf(ByVal Value As Single) As Single
    Declare Function ceilf(ByVal Value As Single) As Single
    Declare Function roundf(ByVal Value As Single) As Single
    Declare Function truncf(ByVal Value As Single) As Single
    Declare Function AliasCeil Alias "ceil"(ByVal Value As Double) As Double
    Declare Function DefaultCeil Alias "ceil"(ByVal Value As Double = 2.0) As Double
    Declare Function WrongResult Alias "floor"(ByVal Value As Double) As Long
    Declare Function WrongParameter Alias "ceil"(ByVal Value As Long) As Double
    Declare Function ReferenceParameter Alias "round"(ByRef Value As Double) As Double
    Declare Function WrongArity Alias "floor"(ByVal Value As Double, ByVal Extra As Double) As Double
    Declare Function UppercaseAlias Alias "CEIL"(ByVal Value As Double) As Double
    Declare Function OtherLibraryAlias Alias "custom_round"(ByVal Value As Double) As Double
    Declare Function LongDoubleAlias Alias "floorl"(ByVal Value As Double) As Double
End Extern

Print Int(2.0), Fix(3.0) ' ROUND: Int,Fix
Print Int(&H1!), Fix(&O1#) ' ROUND: Int,Fix
Print floor(2.0), ceil(3.0), round(4.0), trunc(5.0) ' ROUND: floor,ceil,round,trunc
Print floorf(2.0F), ceilf(3.0F), roundf(4.0F), truncf(5.0F) ' ROUND: floorf,ceilf,roundf,truncf
Print AliasCeil(2.0) ' ROUND: AliasCeil
Print floor((2.0)), round(((3.0))) ' ROUND: floor,round

Dim MutableValue As Double = 2.0
Const NamedValue As Double = 2.0
Print floor(MutableValue), ceil(NamedValue), round(1.0 + 1.0)
Print floor(2), floor(-2.0), floor(+2.0), floor(CDbl(2.0))
Print floor(1.25), ceil(1.25), round(1.25), trunc(1.25)
Print floorf(1.00000001F), roundf(1.00000001F)
Print floor(2.0F), floorf(2.0)
Print DefaultCeil()
Print WrongResult(2.0), WrongParameter(2), WrongArity(2.0, 3.0)
Print ReferenceParameter(MutableValue), UppercaseAlias(2.0), OtherLibraryAlias(2.0), LongDoubleAlias(2.0)
Print CInt(2.0), CLng(2.0)

#define ROUND_OPERAND 6.0
#define ROUND_CALL floor(7.0)
Print ceil(ROUND_OPERAND) ' ROUND: ceil
Print ROUND_CALL ' ROUND: ROUND_CALL
#macro ROUND_BODY(Value)
    Print round(Value)
#endmacro
ROUND_BODY(8.0) ' ROUND: ROUND_BODY

Namespace UserMath
    Function floor(ByVal Value As Double) As Double
        Return Value + 1.0
    End Function
End Namespace
Print UserMath.floor(2.0)
Dim Callback As Function Cdecl(ByVal As Double) As Double = @floor
Print Callback(2.0)

#if 0
Print floor(9.0)
#endif
Print "floor(9.0) is text, not a call"
' floor(9.0) is a comment, not a call.

' Limit-spelling controls intentionally elicit warning 8, not callback ABI warnings.
' The f64 spelling matters before Single narrowing, including its late exponent.
Print floorf(0.0000000000000000000000000000000000000000000000000000000000000000000000100000000e71F) ' ROUND: floorf
Print floorf(0.0000000000000000000000000000000000000000000000000000000000000000000000100000001e71F)

' Complete original payloads must not be lost to the short canonical buffer.
Print Int(2.000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000F) ' ROUND: Int
Print floorf(2.000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000F) ' ROUND: floorf

' end of test_unused_rounding_complete.bas
