' Project: fb-linter upstream numeric review
' File: test_upstream_numeric_review_native.bas
' Purpose: Observe remainder signs, native coercions and mask spelling parity.
' Responsibilities: Bounded arithmetic and single-evaluation observations.
' This file intentionally does NOT rewrite or run exceptional arithmetic.
#lang "fb"
Dim Shared As Long Calls, Observations
Function Number(ByVal Value As Long) As Long
    Calls += 1
    Return Value
End Function
Sub Check(ByVal Condition As Integer, ByVal Code As Integer)
    If Condition = 0 Then Print "FAIL="; Code: End 1
    Observations += 1
End Sub
For LeftValue As Long = -12 To 12
    For RightValue As Long = -4 To 4
        If RightValue = 0 Then Continue For
        Dim As Long RemainderValue = LeftValue Mod RightValue
        Check LeftValue = (LeftValue \ RightValue) * RightValue + RemainderValue, 1
        Check (RemainderValue = 0) OrElse ((RemainderValue < 0) = (LeftValue < 0)), 2
        Check Abs(RemainderValue) < Abs(RightValue), 3
        Check ((LeftValue Mod RightValue) = 0) = ((LeftValue Mod -RightValue) = 0), 4
    Next RightValue
    Check (LeftValue And 99) = (LeftValue And &H63), 5
    Check (LeftValue Or Not 100) = (LeftValue Or Not &H64), 6
    Check (LeftValue Xor -101) = (LeftValue Xor -&H65), 7
    Check (LeftValue And CLng(102)) = (LeftValue And CLng(&H66)), 8
Next LeftValue
Check (-7.5 Mod 3.5) = (CInt(-7.5) Mod CInt(3.5)), 9
Check (-7.5 Mod -3.5) = (CInt(-7.5) Mod CInt(-3.5)), 10
Check (-7 Mod -3) = -1, 11
Calls = 0
Dim As Long Result = Number(-7) Mod Number(3)
Check Result = -1 AndAlso Calls = 2, 12
Calls = 0
Result = Number(200) And 99
Check Result = (200 And &H63) AndAlso Calls = 1, 13
Dim As ULongInt Wide = &H8000000000000000ull
Check (Wide And 18446744073709551614ull) = (Wide And &HFFFFFFFFFFFFFFFEull), 14
Print "NUMERIC_REVIEW_NATIVE="; Observations
' end of test_upstream_numeric_review_native.bas
