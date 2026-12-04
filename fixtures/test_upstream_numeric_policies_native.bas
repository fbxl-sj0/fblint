' Project: fb-linter upstream numeric observations
' File: test_upstream_numeric_policies_native.bas
' Purpose: Observe values, selected types and evaluation counts of advice.
' Responsibilities: Finite floating negation, integer promotion and division effects.
' This file intentionally does NOT promise preservation of NaN exception state.
#lang "fb"

' These tests are single-threaded. Each expression starts with a fresh counter.
Dim Shared As Integer ReadCount
Function ReadLong(ByVal Item As Long) As Long
    ReadCount += 1
    Return Item
End Function
Function ReadDouble(ByVal Item As Double) As Double
    ReadCount += 1
    Return Item
End Function
Function ReadSingle(ByVal Item As Single) As Single
    ReadCount += 1
    Return Item
End Function

' IEEE binary64 storage is observed as bits so signed zero is not hidden by =.
Union DoubleStorage
    Value As Double
    Bits As ULongInt
End Union
Type NumericObservation
    IntegerValue As LongInt
    FloatingBits As ULongInt
    Kind As Integer
    Calls As Integer
End Type
Function Observe Overload(ByVal Item As Long) As NumericObservation
    Dim As NumericObservation Result
    Result.IntegerValue = Item: Result.Kind = 1: Result.Calls = ReadCount
    Return Result
End Function
Function Observe Overload(ByVal Item As LongInt) As NumericObservation
    Dim As NumericObservation Result
    Result.IntegerValue = Item: Result.Kind = 2: Result.Calls = ReadCount
    Return Result
End Function
Function Observe Overload(ByVal Item As Single) As NumericObservation
    Dim As NumericObservation Result
    Dim As DoubleStorage Stored
    Stored.Value = Item
    Result.FloatingBits = Stored.Bits: Result.Kind = 3: Result.Calls = ReadCount
    Return Result
End Function
Function Observe Overload(ByVal Item As Double) As NumericObservation
    Dim As NumericObservation Result
    Dim As DoubleStorage Stored
    Stored.Value = Item
    Result.FloatingBits = Stored.Bits: Result.Kind = 4: Result.Calls = ReadCount
    Return Result
End Function
Sub CompareObservations(ByRef Original As NumericObservation, ByRef Replacement As NumericObservation)
    If Original.IntegerValue <> Replacement.IntegerValue OrElse Original.FloatingBits <> Replacement.FloatingBits OrElse _
       Original.Kind <> Replacement.Kind OrElse Original.Calls <> 1 OrElse Replacement.Calls <> 1 Then End 1
End Sub

Dim As Integer ObservationCount
For Number As Long = -12 To 12
    ReadCount = 0
    Dim As NumericObservation Original = Observe(ReadLong(Number) * -1)
    ReadCount = 0
    Dim As NumericObservation Replacement = Observe(Cast(TypeOf(Number * -1), _
        -Cast(TypeOf(Number * -1), ReadLong(Number))))
    CompareObservations Original, Replacement
    ObservationCount += 1

    ReadCount = 0
    Original = Observe(-1 * ReadLong(Number))
    ReadCount = 0
    Replacement = Observe(Cast(TypeOf(-1 * Number), -Cast(TypeOf(-1 * Number), ReadLong(Number))))
    CompareObservations Original, Replacement
    ObservationCount += 1

    ReadCount = 0
    Dim As Long Divided = ReadLong(Number) \ 5
    If ReadCount <> 1 OrElse Divided <> Fix(CDbl(Number) / 5.0) Then End 2
    ReadCount = 0
    Dim As Long Remainder = ReadLong(Number) Mod 5
    If ReadCount <> 1 OrElse Remainder <> Number - Divided * 5 Then End 3
    ObservationCount += 2
Next Number

Dim As Double Values(0 To 6) = {-4.5, -1.0, 0.0, 1.0, 3.25, 1.0e-200, 1.0e200}
For Index As Integer = 0 To 6
    Dim As Double Item = Values(Index)
    ReadCount = 0
    Dim As NumericObservation Original = Observe(ReadDouble(Item) * -1.0)
    ReadCount = 0
    Dim As NumericObservation Replacement = Observe(-ReadDouble(Item))
    CompareObservations Original, Replacement
    ObservationCount += 1
    ReadCount = 0
    Original = Observe(-1 * ReadDouble(Item))
    ReadCount = 0
    Replacement = Observe(-ReadDouble(Item))
    CompareObservations Original, Replacement
    ObservationCount += 1
Next Index

For Number As Integer = -3 To 3
    Dim As Single Item = Number / 2.0
    ReadCount = 0
    Dim As NumericObservation Original = Observe(ReadSingle(Item) * -1.0F)
    ReadCount = 0
    Dim As NumericObservation Replacement = Observe(-ReadSingle(Item))
    CompareObservations Original, Replacement
    ObservationCount += 1
    ReadCount = 0
    Original = Observe(ReadSingle(Item) * -1.0)
    ReadCount = 0
    Replacement = Observe(-CDbl(ReadSingle(Item)))
    CompareObservations Original, Replacement
    ObservationCount += 1
Next Number

' A negative-zero input must produce positive zero on either finite form.
Dim As DoubleStorage NegativeZero
NegativeZero.Bits = &h8000000000000000ull
ReadCount = 0
Dim As NumericObservation Original = Observe(ReadDouble(NegativeZero.Value) * -1.0)
ReadCount = 0
Dim As NumericObservation Replacement = Observe(-ReadDouble(NegativeZero.Value))
CompareObservations Original, Replacement
ObservationCount += 1

' Division/Mod compound destinations must still evaluate their address once.
Dim As Long ValuesByIndex(0 To 0) = {17}
ReadCount = 0
ValuesByIndex(ReadLong(0)) \= 5
If ReadCount <> 1 OrElse ValuesByIndex(0) <> 3 Then End 4
ValuesByIndex(0) = 17: ReadCount = 0
ValuesByIndex(ReadLong(0)) Mod= 5
If ReadCount <> 1 OrElse ValuesByIndex(0) <> 2 Then End 5
ObservationCount += 2

If ObservationCount <> 131 Then End 6
Print "UPSTREAM_NUMERIC_NATIVE_PASS observations="; LTrim(Str(ObservationCount))
' end of test_upstream_numeric_policies_native.bas
