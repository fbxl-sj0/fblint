' Project: fb-linter regression fixtures
' File: test_divide_zero_semantics.bas
' Purpose: Exercise path-proven integer division and remainder by zero.
' Responsibilities: Positive paths, joins, mutations, storage and type refusals.
' This file intentionally does NOT execute any procedure that divides by zero.
#Lang "fb"

Private Enum DivideCode
    DivideCodeZero = 0
    DivideCodeOne = 1
End Enum

Private Type DivideHolder
    Value As Integer
End Type

Private Dim Shared SharedDivisor As Integer

Sub Consume(ByVal Value As Integer)
    If Value = &H7FFFFFFF Then Print Value
End Sub

Sub ReplaceValue(ByRef Value As Integer)
    Value = 1
End Sub

Function RuntimeValue() As Integer
    Return 0
End Function

Sub EqualGuard(ByVal Divisor As Integer)
    Dim Result As Integer
    If Divisor = 0 Then
        Result = 100 \ Divisor ' EXPECT: FBL-NUM-046
    End If
    Consume Result
End Sub

Sub ReverseEqualModulo(ByVal Divisor As Integer)
    Dim Result As Integer
    If 0 = Divisor Then
        Result = 100 Mod Divisor ' EXPECT: FBL-NUM-046
    End If
    Consume Result
End Sub

Sub InequalityElse(ByVal Divisor As Integer)
    Dim Result As Integer
    If Divisor <> 0 Then
        Result = Divisor
    Else
        Result = 90 \ Divisor ' EXPECT: FBL-NUM-046
    End If
    Consume Result
End Sub

Sub AssignedZero()
    Dim Divisor As Integer = 1
    Dim Result As Integer
    Divisor = 0
    Result = 80 \ Divisor ' EXPECT: FBL-NUM-046
    Consume Result
End Sub

' FreeBASIC initializes ordinary scalar locals before their first statement.
Sub DefaultInitializedZero()
    Dim Divisor As Integer
    Consume 75 \ Divisor ' EXPECT: FBL-NUM-046
End Sub

Sub ZeroPreservingUnary()
    Dim Divisor As Integer = 0
    Dim Result As Integer
    Divisor = -Divisor
    Result = 70 \ Divisor ' EXPECT: FBL-NUM-046
    Consume Result
End Sub

Sub ConvertedZero()
    Dim Divisor As LongInt = 0
    Dim Result As Integer
    Result = 60 \ CInt(Divisor) ' EXPECT: FBL-NUM-046
    Consume Result
End Sub

Sub TruthElse(ByVal Divisor As Integer)
    Dim Result As Integer
    If Divisor Then
        Result = Divisor
    Else
        Result = 50 Mod Divisor ' EXPECT: FBL-NUM-046
    End If
    Consume Result
End Sub

Sub JoinedZero(ByVal ChooseLeft As Boolean)
    Dim Divisor As Integer = 1
    Dim Result As Integer
    If ChooseLeft Then
        Divisor = 0
    Else
        Divisor = 0
    End If
    Result = 40 \ Divisor ' EXPECT: FBL-NUM-046
    Consume Result
End Sub

Sub LoopGuard(ByVal Divisor As Integer, ByVal KeepGoing As Boolean)
    Dim Result As Integer
    Do While KeepGoing
        If Divisor = 0 Then
            Result = 30 \ Divisor ' EXPECT: FBL-NUM-046
        End If
        Divisor = 1
        KeepGoing = FALSE
    Loop
    Consume Result
End Sub

Sub EnumGuard(ByVal Divisor As DivideCode)
    Dim Result As Integer
    If Divisor = DivideCodeZero Then
        Result = 20 Mod Divisor ' EXPECT: FBL-NUM-046
    End If
    Consume Result
End Sub

' A nonzero branch proves safety.
Sub NonzeroGuard(ByVal Divisor As Integer)
    Dim Result As Integer
    If Divisor <> 0 Then Result = 100 \ Divisor
    Consume Result
End Sub

' A join containing zero and nonzero is deliberately unknown.
Sub MixedJoin(ByVal ChooseZero As Boolean)
    Dim Divisor As Integer
    If ChooseZero Then
        Divisor = 0
    Else
        Divisor = 1
    End If
    Consume 100 \ Divisor
End Sub

Sub ReassignedNonzero()
    Dim Divisor As Integer = 0
    Divisor = 1
    Consume 100 Mod Divisor
End Sub

' The callee body is not an interprocedural value proof.
Sub RuntimeUnknown()
    Dim Divisor As Integer = RuntimeValue()
    Consume 100 \ Divisor
End Sub

' A ByRef call invalidates the local value history before the division.
Sub EscapedLocal()
    Dim Divisor As Integer = 0
    ReplaceValue Divisor
    Consume 100 \ Divisor
End Sub

' ByRef parameters can change through an alias outside the local graph.
Sub ByRefInput(ByRef Divisor As Integer)
    If Divisor = 0 Then Consume 100 \ Divisor
End Sub

Sub StaticStorage()
    Static Divisor As Integer
    If Divisor = 0 Then Consume 100 \ Divisor
End Sub

Sub SharedStorage()
    If SharedDivisor = 0 Then Consume 100 \ SharedDivisor
End Sub

Sub AggregateStorage()
    Dim Holder As DivideHolder
    Dim Values(0 To 1) As Integer
    Holder.Value = 0
    Values(0) = 0
    Consume 100 \ Holder.Value
    Consume 100 Mod Values(0)
End Sub

' Slash is floating division in FreeBASIC and is outside this rule.
Sub FloatingDivision(ByVal Divisor As Double)
    Dim Result As Double
    If Divisor = 0 Then Result = 100 / Divisor
    If Result > 0 Then Print Result
End Sub

' Narrowing can turn a nonzero source value into a zero divisor. The current
' proof never treats a nonzero source state as a nonzero converted value.
Sub NarrowedValue()
    Dim Divisor As Integer = 256
    Consume 100 \ CByte(Divisor)
End Sub

' The compiler removes a zero-preserving + 0 identity before value flow.
Sub ComputedValue(ByVal Divisor As Integer)
    If Divisor = 0 Then Consume 100 \ (Divisor + 0) ' EXPECT: FBL-NUM-046
End Sub

' end of test_divide_zero_semantics.bas
