' Project: fb-linter widening overload controls
' File: late_widening_overloads.bas
' Purpose: Distinguish user-defined results from built-in arithmetic.
' Responsibilities: Overloaded operations and conversions with fixed-width results.
' This file intentionally does NOT execute the operators.
Type Operand
    value As Long
    Declare Operator Cast() As Long
End Type
Operator Operand.Cast() As Long
    Return value
End Operator
Operator *(ByRef lhs As Operand, ByRef rhs As Operand) As Long
    Return lhs.value * rhs.value
End Operator
Sub Overloads(ByRef lhs As Operand, ByRef rhs As Operand)
    Dim As LongInt value = CLngInt(lhs * rhs)
    Dim As Integer<128> wide = CInt<128>(lhs * rhs)
    value = lhs * rhs
    wide = lhs * rhs
    value = CLngInt(Cast(Long, lhs))
End Sub
' end of late_widening_overloads.bas
