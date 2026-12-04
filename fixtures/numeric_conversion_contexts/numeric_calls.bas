' Project: fb-linter numeric context qualification
' File: numeric_calls.bas
' Purpose: Exercise selected formal conversions without running unsafe inputs.
' Responsibilities: Native argument modes, overload selection and quiet controls.
' This file intentionally does NOT execute any declared external procedure.
#lang "fb"

Declare Sub TakeShort(ByVal value As Short)
Declare Sub TakeWide Cdecl(ByVal first As LongInt, ByVal second As LongInt)
Declare Sub TakeConst(ByRef value As Const Short)
Declare Sub TakeOverloaded Overload(ByVal value As Short)
Declare Sub TakeOverloaded Overload(ByVal value As Double)
Declare Sub TakeVarargs Cdecl(ByVal first As Long, ...)

Sub Review(ByVal number As Long, ByVal fraction As Double)
    TakeShort(number) ' NARROW: number
    TakeShort(12)
    TakeShort(40000) ' NARROW: 40000
    TakeShort(CShort(number))
    TakeWide(number * number, number * number) ' WIDE: *@1, *@2
    TakeOverloaded(fraction)
    TakeVarargs(1, number, fraction)
    Dim indirect As Sub(ByVal value As Short) = @TakeShort
    indirect(number) ' NARROW: number
    TakeShort(fraction + 0.5) ' ROUND: fraction
    TakeConst(fraction + 0.5) ' ROUND: fraction
    indirect(0.5 + fraction) ' ROUND: 0.5
    TakeWide(fraction + 0.5, 0.5 + fraction) ' ROUND: (fraction, 0.5@2
End Sub

' end of numeric_calls.bas
