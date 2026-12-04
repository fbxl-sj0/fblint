' Project: fb-linter integer rounding tests
' File: test_integer_rounding_runtime.bas
' Purpose: Verify native values, evaluation counts and required copy barriers.
' Responsibilities: Small safe executable checks independent of lint decisions.
' This file intentionally does NOT parse semantic metadata or implement a rule.
#lang "fb"
' Static fixture-owned storage keeps the ByRef return valid across calls.
Dim Shared StoredNumber As Integer = 17
Dim Shared CallCount As Integer

Function NextValue() As Integer
    CallCount += 1
    Return 7
End Function
Function ReferenceValue() ByRef As Integer
    CallCount += 1
    Return StoredNumber
End Function
Sub ChangeValue(ByRef Destination As Integer)
    Destination = 99
End Sub

ChangeValue Int(StoredNumber)
If StoredNumber <> 17 Then End 1
ChangeValue (Fix(StoredNumber))
If StoredNumber <> 17 Then End 2
ChangeValue Int(ReferenceValue())
If StoredNumber <> 17 OrElse CallCount <> 1 Then End 3
ChangeValue ReferenceValue()
If StoredNumber <> 99 OrElse CallCount <> 2 Then End 4
StoredNumber = 17

Dim RoundedValue As Integer = Int(NextValue())
If RoundedValue <> 7 OrElse CallCount <> 3 Then End 5
Dim DirectValue As Integer = NextValue()
If DirectValue <> RoundedValue OrElse CallCount <> 4 Then End 6
Dim LargeValue As Integer = CInt(&h20000000000001LL)
Dim LargeIntValue As Integer = Int(LargeValue)
Dim LargeFixValue As Integer = Fix(LargeValue)
If LargeIntValue <> LargeValue OrElse LargeFixValue <> LargeValue Then End 7
Print "INTEGER_ROUNDING_RUNTIME=passed; calls="; CallCount
End 0
' end of test_integer_rounding_runtime.bas
