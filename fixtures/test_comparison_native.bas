' Project: fb-linter comparison fixtures
' File: test_comparison_native.bas
' Purpose: Prove suggested expressions preserve values and evaluation counts.
' Responsibilities: Integer truth, Boolean truth and constant operand order.
' This file intentionally does NOT assert equivalence for overloaded operators.
' The single-threaded oracle resets its counter before every expression.
Dim Shared As Integer Calls
Function ReadInteger(ByVal Value As Integer) As Integer
    Calls += 1
    Return Value
End Function
Function ReadBoolean(ByVal Value As Boolean) As Boolean
    Calls += 1
    Return Value
End Function
Function ArgumentKind Overload(ByVal Value As Boolean) As Integer
    Return 1
End Function
Function ArgumentKind Overload(ByVal Value As Integer) As Integer
    Return 2
End Function
For Value As Integer = -3 To 3
    Calls = 0
    Dim As Integer Original = (ReadInteger(Value) = 0)
    If Calls <> 1 Then End 1
    Calls = 0
    Dim As Integer Changed = CInt(Not CBool(ReadInteger(Value)))
    If Calls <> 1 OrElse Original <> Changed Then End 2
    Calls = 0
    Original = (0 <> ReadInteger(Value))
    If Calls <> 1 Then End 3
    Calls = 0
    Changed = CInt(CBool(ReadInteger(Value)))
    If Calls <> 1 OrElse Original <> Changed Then End 4
    Calls = 0
    Original = (2 <= ReadInteger(Value))
    If Calls <> 1 Then End 5
    Calls = 0
    Changed = (ReadInteger(Value) >= 2)
    If Calls <> 1 OrElse Original <> Changed Then End 6
    If ArgumentKind(Value <> 0) <> ArgumentKind(CInt(CBool(Value))) Then End 9
    If ArgumentKind(Value <> 0) = ArgumentKind(CBool(Value)) Then End 10
    If -(Value <> 0) <> -CInt(CBool(Value)) Then End 11
    If ArgumentKind((Value < 3) = True) <> ArgumentKind(Value < 3) Then End 12
    If ArgumentKind((Value < 3) = True) = ArgumentKind(CBool(Value < 3)) Then End 13
Next Value
For Value As Integer = 0 To 1
    Dim As Boolean Flag = CBool(Value)
    Calls = 0
    Dim As Boolean Original = (ReadBoolean(Flag) = False)
    If Calls <> 1 Then End 7
    Calls = 0
    Dim As Boolean Changed = Not ReadBoolean(Flag)
    If Calls <> 1 OrElse Original <> Changed Then End 8
Next Value
Print "Comparison values and evaluation counts match."
' end of test_comparison_native.bas
