' Project: fb-linter upstream comparison fixtures
' File: test_upstream_boolean_native.bas
' Purpose: Observe values, result types and evaluation counts of suggested forms.
' Responsibilities: Boolean operand order, normalized Integer values and folding.
' This file intentionally does NOT execute a linter-produced automatic rewrite.
#lang "fb"

Type Observation
    Value As Integer
    Kind As Integer
    Calls As Integer
End Type

' This oracle is single-threaded. Each source expression owns one fresh counter.
Dim Shared As Integer ReadCount
Function ReadFlag(ByVal FlagValue As Boolean) As Boolean
    ReadCount += 1
    Return FlagValue
End Function

Function Observe Overload(ByVal ObservedValue As Boolean) As Observation
    Dim As Observation Result
    Result.Value = CInt(ObservedValue)
    Result.Kind = 1
    Result.Calls = ReadCount
    Return Result
End Function

Function Observe Overload(ByVal ObservedValue As Integer) As Observation
    Dim As Observation Result
    Result.Value = ObservedValue
    Result.Kind = 2
    Result.Calls = ReadCount
    Return Result
End Function

Sub CheckObservation(ByRef Original As Observation, ByRef Replacement As Observation)
    If Original.Value <> Replacement.Value OrElse Original.Kind <> Replacement.Kind OrElse _
       Original.Calls <> Replacement.Calls Then End 1
End Sub

Dim As Integer ObservationCount
For Number As Integer = -3 To 3
    Dim As Boolean Flag = CBool(Number)
    For CaseIndex As Integer = 0 To 7
        Dim As Observation Original, Replacement
        ReadCount = 0
        Select Case CaseIndex
        Case 0: Original = Observe(ReadFlag(Flag) = True)
        Case 1: Original = Observe(ReadFlag(Flag) = False)
        Case 2: Original = Observe(ReadFlag(Flag) <> True)
        Case 3: Original = Observe(ReadFlag(Flag) <> False)
        Case 4: Original = Observe(True = ReadFlag(Flag))
        Case 5: Original = Observe(False = ReadFlag(Flag))
        Case 6: Original = Observe(True <> ReadFlag(Flag))
        Case 7: Original = Observe(False <> ReadFlag(Flag))
        End Select
        If ReadCount <> 1 Then End 2
        ReadCount = 0
        If CaseIndex = 1 OrElse CaseIndex = 2 OrElse CaseIndex = 5 OrElse CaseIndex = 6 Then
            Replacement = Observe(Not ReadFlag(Flag))
        Else
            Replacement = Observe(ReadFlag(Flag))
        End If
        If ReadCount <> 1 Then End 3
        CheckObservation Original, Replacement
        ObservationCount += 1
    Next CaseIndex

    ReadCount = 0
    Dim As Observation Original = Observe((Number < 5) = True)
    Dim As Observation Replacement = Observe(Number < 5)
    CheckObservation Original, Replacement
    ObservationCount += 1

    ReadCount = 0
    Original = Observe((Flag AndAlso ReadFlag(True)) = True)
    ReadCount = 0
    Replacement = Observe(Flag AndAlso ReadFlag(True))
    CheckObservation Original, Replacement
    ObservationCount += 1

    ReadCount = 0
    Original = Observe((Flag OrElse ReadFlag(False)) <> False)
    ReadCount = 0
    Replacement = Observe(Flag OrElse ReadFlag(False))
    CheckObservation Original, Replacement
    ObservationCount += 1
Next Number

ReadCount = 0
Dim As Observation Original = Observe(True = False)
Dim As Observation Replacement = Observe(False)
CheckObservation Original, Replacement
Original = Observe(True <> False)
Replacement = Observe(True)
CheckObservation Original, Replacement
Original = Observe(CBool(1) = CBool(0))
Replacement = Observe(False)
CheckObservation Original, Replacement
Original = Observe((3 < 5) = True)
Replacement = Observe(CInt(True))
CheckObservation Original, Replacement
ObservationCount += 4
If ObservationCount <> 81 Then End 4
Print "UPSTREAM_BOOLEAN_NATIVE_PASS observations="; LTrim(Str(ObservationCount))
' end of test_upstream_boolean_native.bas
