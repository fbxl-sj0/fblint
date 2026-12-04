' Project: fb-linter comparison fixtures
' File: test_comparison_native_qb.bas
' Purpose: Prove QB-compatible conversions preserve exact result types.
' Responsibilities: Values, widths and single evaluation of both truth forms.
' This file intentionally does NOT use FB-only Boolean declarations.
#lang "qb"
' The single-threaded oracle resets its counter before every expression.
Dim Shared Calls As Integer
Function ReadInteger(ByVal Value As Integer) As Integer
    Calls = Calls + 1
    ReadInteger = Value
End Function
Dim Value As Integer
Dim Original As __TypeOf(Value <> 0)
Dim Changed As __TypeOf(Value <> 0)
For Value = -3 To 3
    Calls = 0
    Original = (ReadInteger(Value) <> 0)
    If Calls <> 1 Then End 1
    Calls = 0
    Changed = __Cast(__TypeOf(Value <> 0), __CBool(ReadInteger(Value)))
    If Calls <> 1 Or Original <> Changed Then End 2
    Calls = 0
    Original = (ReadInteger(Value) = 0)
    If Calls <> 1 Then End 3
    Calls = 0
    Changed = __Cast(__TypeOf(Value = 0), Not __CBool(ReadInteger(Value)))
    If Calls <> 1 Or Original <> Changed Then End 4
Next Value
If __SizeOf(Changed) <> __SizeOf(Value <> 0) Then End 5
Print "QB comparison values and evaluation counts match."
' end of test_comparison_native_qb.bas
