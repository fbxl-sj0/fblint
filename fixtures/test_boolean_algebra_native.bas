' Project: fb-linter native regression tests
' File: test_boolean_algebra_native.bas
' Purpose: Prove the advertised Boolean algebra forms preserve runtime behavior.
' Responsibilities: Integral promotion, IEEE NaN, values and evaluation counts.
' This file intentionally does NOT execute the static-analysis fixture.
#Lang "fb"

Function ReadFlag(ByRef Calls As Integer, ByVal Value As Boolean) As Boolean
    Calls += 1
    Return Value
End Function

Function ZeroValue() As Double
    Return 0.0
End Function

Function ValueKind Overload(ByVal Value As Boolean) As Integer
    Return 1
End Function

Function ValueKind Overload(ByVal Value As Byte) As Integer
    Return 2
End Function

Function ValueKind Overload(ByVal Value As UByte) As Integer
    Return 3
End Function

Function ValueKind Overload(ByVal Value As Integer) As Integer
    Return 4
End Function

Function ValueKind Overload(ByVal Value As UInteger) As Integer
    Return 5
End Function

Sub VerifyBooleanValues(ByVal LeftValue As Boolean, ByVal RightValue As Boolean)
    Dim As Boolean Original, Rewritten
    Dim As Integer OriginalCalls, RewrittenCalls
    Original = Not (Not ReadFlag(OriginalCalls, LeftValue))
    Rewritten = ReadFlag(RewrittenCalls, LeftValue)
    If Original <> Rewritten OrElse OriginalCalls <> 1 OrElse RewrittenCalls <> 1 Then End 1

    OriginalCalls = 0: RewrittenCalls = 0
    Original = (Not ReadFlag(OriginalCalls, LeftValue)) And (Not ReadFlag(OriginalCalls, RightValue))
    Rewritten = Not (ReadFlag(RewrittenCalls, LeftValue) Or ReadFlag(RewrittenCalls, RightValue))
    If Original <> Rewritten OrElse OriginalCalls <> 2 OrElse RewrittenCalls <> 2 Then End 1

    OriginalCalls = 0: RewrittenCalls = 0
    Original = (Not ReadFlag(OriginalCalls, LeftValue)) Or (Not ReadFlag(OriginalCalls, RightValue))
    Rewritten = Not (ReadFlag(RewrittenCalls, LeftValue) And ReadFlag(RewrittenCalls, RightValue))
    If Original <> Rewritten OrElse OriginalCalls <> 2 OrElse RewrittenCalls <> 2 Then End 1

    OriginalCalls = 0: RewrittenCalls = 0
    Original = (Not ReadFlag(OriginalCalls, LeftValue)) AndAlso (Not ReadFlag(OriginalCalls, RightValue))
    Rewritten = Not (ReadFlag(RewrittenCalls, LeftValue) OrElse ReadFlag(RewrittenCalls, RightValue))
    If Original <> Rewritten OrElse OriginalCalls <> RewrittenCalls Then End 1

    OriginalCalls = 0: RewrittenCalls = 0
    Original = (Not ReadFlag(OriginalCalls, LeftValue)) OrElse (Not ReadFlag(OriginalCalls, RightValue))
    Rewritten = Not (ReadFlag(RewrittenCalls, LeftValue) AndAlso ReadFlag(RewrittenCalls, RightValue))
    If Original <> Rewritten OrElse OriginalCalls <> RewrittenCalls Then End 1

    If (LeftValue And True) <> LeftValue OrElse (LeftValue Or False) <> LeftValue Then End 1
    If (True AndAlso LeftValue) <> LeftValue OrElse (False OrElse LeftValue) <> LeftValue Then End 1
    If (LeftValue Xor False) <> LeftValue OrElse (LeftValue Xor True) <> (Not LeftValue) Then End 1
    If (LeftValue Eqv True) <> LeftValue OrElse (LeftValue Eqv False) <> (Not LeftValue) Then End 1
    If (True Imp LeftValue) <> LeftValue OrElse (LeftValue Imp False) <> (Not LeftValue) Then End 1
    If (LeftValue Imp True) <> True OrElse (False Imp LeftValue) <> True Then End 1

    ' A constant result is not permission to erase an evaluated function call.
    OriginalCalls = 0
    Original = ReadFlag(OriginalCalls, LeftValue) AndAlso False
    If Original <> False OrElse OriginalCalls <> 1 Then End 1
    OriginalCalls = 0
    Original = False AndAlso ReadFlag(OriginalCalls, LeftValue)
    If Original <> False OrElse OriginalCalls <> 0 Then End 1
End Sub

For LeftValue As Integer = 0 To 1
    For RightValue As Integer = 0 To 1
        VerifyBooleanValues CBool(LeftValue), CBool(RightValue)
    Next RightValue
Next LeftValue

For Number As Integer = -128 To 127
    Dim As Byte NarrowValue = CByte(Number)
    Dim As TypeOf(Not (Not NarrowValue)) Original = Not (Not NarrowValue)
    Dim As TypeOf(Not (Not NarrowValue)) Rewritten = Cast(TypeOf(Not (Not NarrowValue)), NarrowValue)
    If Original <> Rewritten OrElse Original <> Number Then End 1
    If ValueKind(Not (Not NarrowValue)) <> ValueKind(Cast(TypeOf(Not (Not NarrowValue)), NarrowValue)) Then End 1
    If ValueKind(Not (Not NarrowValue)) = ValueKind(NarrowValue) Then End 1
Next Number

For Number As Integer = 0 To 255
    Dim As UByte NarrowValue = CUByte(Number)
    If (Not (Not NarrowValue)) <> Cast(TypeOf(Not (Not NarrowValue)), NarrowValue) Then End 1
    If ValueKind(Not (Not NarrowValue)) <> ValueKind(Cast(TypeOf(Not (Not NarrowValue)), NarrowValue)) Then End 1
Next Number

For LeftValue As Integer = -3 To 3
    For RightValue As Integer = -3 To 3
        If (Not (LeftValue = RightValue)) <> (LeftValue <> RightValue) Then End 1
        If (Not (LeftValue <> RightValue)) <> (LeftValue = RightValue) Then End 1
        If (Not (LeftValue < RightValue)) <> (LeftValue >= RightValue) Then End 1
        If (Not (LeftValue > RightValue)) <> (LeftValue <= RightValue) Then End 1
        If (Not (LeftValue <= RightValue)) <> (LeftValue > RightValue) Then End 1
        If (Not (LeftValue >= RightValue)) <> (LeftValue < RightValue) Then End 1
    Next RightValue
Next LeftValue

' Floating NOT first converts to an integer. The replacement must perform
' that conversion too, rather than return the original floating value.
For Number As Integer = -39 To 39
    Dim As Double RealValue = Number / 10.0
    Dim As TypeOf(Not (Not RealValue)) Original = Not (Not RealValue)
    Dim As TypeOf(Not (Not RealValue)) Rewritten = Cast(TypeOf(Not (Not RealValue)), RealValue)
    If Original <> Rewritten Then End 1
    If (RealValue AndAlso True) <> Cast(TypeOf(RealValue AndAlso True), CBool(RealValue)) Then End 1
    If (RealValue OrElse False) <> Cast(TypeOf(RealValue OrElse False), CBool(RealValue)) Then End 1
Next Number

' IEEE slash division is used deliberately to construct an unordered value.
' The ordered comparison's inverse is not a valid replacement in this case.
Dim As Double NanValue = ZeroValue() / ZeroValue()
If NanValue = NanValue Then End 1
If (Not (NanValue = 0.0)) <> (NanValue <> 0.0) Then End 1
If (Not (NanValue <> 0.0)) <> (NanValue = 0.0) Then End 1
If (Not (NanValue < 0.0)) = (NanValue >= 0.0) Then End 1
If (Not (NanValue <= 0.0)) = (NanValue > 0.0) Then End 1
If (Not (NanValue > 0.0)) = (NanValue <= 0.0) Then End 1
If (Not (NanValue >= 0.0)) = (NanValue < 0.0) Then End 1
If (Not (Not NanValue)) <> Cast(TypeOf(Not (Not NanValue)), NanValue) Then End 1
If (NanValue AndAlso True) <> Cast(TypeOf(NanValue AndAlso True), CBool(NanValue)) Then End 1

' The pointer is only converted/tested, never dereferenced. A nonzero address
' with a zero low byte catches accidental narrowing before Boolean conversion.
Dim As Any Ptr PointerValue = CPtr(Any Ptr, 256)
If (PointerValue OrElse False) <> Cast(TypeOf(PointerValue OrElse False), (PointerValue <> 0)) Then End 1
If (PointerValue OrElse True) = 0 Then End 1

Print "Boolean algebra values, result types and evaluation counts match."
End 0
' end of test_boolean_algebra_native.bas
