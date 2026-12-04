' Project: fb-linter floating wrapper qualification
' File: rounding_wrappers.bas
' Purpose: Preserve the rounding pattern across native floating conversions.
' Responsibilities: Wrapper ownership, exact half values and overload exclusion.
' This file intentionally does NOT execute subject arithmetic.
#lang "fb"
Type BoxedValue
    value As Double
End Type
Operator +(ByRef boxed As Const BoxedValue, ByVal other As Double) As Double
    Return boxed.value + other
End Operator
Declare Sub TakeInteger(ByVal value As Long)
Sub Review(ByVal fraction As Double, ByRef boxed As Const BoxedValue)
    Dim value As Long
    value = CLng(CDbl(fraction + 0.5)) ' ROUND: CLng
    value = CLng(CSng(fraction + 0.5)) ' ROUND: CLng
    value = CLng(CDbl(CSng(0.5 + fraction))) ' ROUND: CLng
    value = CDbl(fraction + 0.5) ' ROUND: CDbl
    value = CLng(CDbl(CLng(fraction + 0.5))) ' ROUND: CLng@2
    value = (CDbl(fraction + 0.5)) And 1 ' ROUND: (CDbl
    TakeInteger(CDbl(fraction + 0.5)) ' ROUND: (CDbl
    value = CLng(CDbl(fraction) + 0.5) ' ROUND: CLng
    value = CLng(boxed + 0.5)
    value = CLng(CDbl(boxed + 0.5))
    value = CLng(CSng(fraction - 0.5))
    value = CLng(CDbl(1.0 + (fraction + 0.5)))
End Sub
' end of rounding_wrappers.bas
