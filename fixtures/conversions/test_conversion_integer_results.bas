' Project: fb-linter numeric conversion regression
' File: test_conversion_integer_results.bas
' Purpose: Verify already-integral results rather than special function names.
' Responsibilities: Integer intrinsics, calls, storage and floating controls.
' This file intentionally does NOT remove casts or execute unknown inputs.
#lang "fb"
Function IntegerResult(ByVal InputValue As Integer) As Integer
    Return InputValue + 1
End Function
Type IntegerHolder
    StoredValue As Integer
End Type
Sub IntegerConversions(ByRef TextValue As String, ByVal InputValue As Integer, ByVal RealValue As Double, _
    Items(Any) As Integer, ByRef Holder As IntegerHolder, ByVal ItemPointer As Integer Ptr)
    Print CInt(Len(TextValue))
    Print CInt(Abs(InputValue))
    Print CInt(Sgn(RealValue))
    Print CInt(Fix(RealValue))
    Print CInt(Int(RealValue))
    Print CInt(IntegerResult(InputValue))
    Print CInt(Holder.StoredValue)
    Print CInt(Items(0))
    Print CInt(*ItemPointer)
    Print CInt(InputValue)
    Print CInt(1)
    Print CInt(CBool(RealValue))
End Sub
' end of test_conversion_integer_results.bas
