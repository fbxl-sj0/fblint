' Project: fb-linter assignment regression discovery
' File: test_assignment_sequences.bas
' Purpose: Exercise reciprocal copies beyond bare local identifiers.
' Responsibilities: Pure places, declaration initializers and branch boundaries.
' This file intentionally does NOT execute pointer copies or propose repairs.

#lang "fb"

Type SequenceRecord
    FirstValue As Integer
    SecondValue As Integer
End Type

Type EffectfulRecord
    FirstValue As Integer
    Declare Operator Let(ByRef Other As EffectfulRecord)
End Type

Operator EffectfulRecord.Let(ByRef Other As EffectfulRecord)
    FirstValue = Other.FirstValue + 1
End Operator

Sub ReciprocalCopies(ByVal Branch As Boolean)
    Dim LeftValue As Integer
    Dim RightValue As Integer
    Dim IndexValue As Integer
    Dim Items(0 To 9) As Integer
    Dim LeftRecord As SequenceRecord
    Dim RightRecord As SequenceRecord
    Dim LeftPointer As Integer Ptr
    Dim RightPointer As Integer Ptr
    Dim LeftText As String
    Dim RightText As String
    Dim EffectfulLeft As EffectfulRecord
    Dim EffectfulRight As EffectfulRecord

    LeftValue = RightValue
    RightValue = LeftValue ' EXPECT: FBL-ASSIGN-001

    LeftRecord.FirstValue = RightRecord.FirstValue
    RightRecord.FirstValue = LeftRecord.FirstValue ' EXPECT: FBL-ASSIGN-001

    Items(IndexValue) = Items(IndexValue + 1)
    Items(IndexValue + 1) = Items(IndexValue) ' EXPECT: FBL-ASSIGN-001

    Items(3) = Items(4)
    Items(2 + 2) = Items(1 + 2) ' EXPECT: FBL-ASSIGN-001

    *LeftPointer = *RightPointer
    *RightPointer = *LeftPointer ' EXPECT: FBL-ASSIGN-001

    LeftText = RightText
    RightText = LeftText ' EXPECT: FBL-ASSIGN-001

    Dim Snapshot As Integer = LeftValue
    LeftValue = Snapshot ' EXPECT: FBL-ASSIGN-001

    LeftValue = RightValue: RightValue = LeftValue ' EXPECT: FBL-ASSIGN-001
    If Branch Then LeftValue = RightValue: RightValue = LeftValue ' EXPECT: FBL-ASSIGN-001

    ' These are different branches, not two executed reciprocal copies.
    If Branch Then
        LeftValue = RightValue
    Else
        RightValue = LeftValue ' QUIET
    End If
    If Branch Then LeftValue = RightValue Else RightValue = LeftValue ' QUIET

    EffectfulLeft = EffectfulRight
    EffectfulRight = EffectfulLeft ' QUIET: custom LET can change the copied value.

    LeftRecord.FirstValue = RightRecord.SecondValue
    RightRecord.FirstValue = LeftRecord.SecondValue ' QUIET: different fields.

    Scope
        ' A comment is not an intervening AST statement.
        LeftValue = RightValue
        ' Keep the pair adjacent while testing actual lexer comment handling.
        RightValue = LeftValue ' EXPECT: FBL-ASSIGN-001
    End Scope
    Scope
        LeftValue = _
            RightValue
        RightValue = _
            LeftValue ' EXPECT: FBL-ASSIGN-001 at the preceding destination.
    End Scope
    Scope
        Print "THEN : ELSE": LeftValue = RightValue: RightValue = LeftValue ' EXPECT: FBL-ASSIGN-001
    End Scope

    ' These have intervening executed statements or different block scopes.
    Scope
        LeftValue = RightValue
        Print "intervening statement"
        RightValue = LeftValue ' QUIET
    End Scope
    Scope
        LeftValue = RightValue
        If Branch Then RightValue = LeftValue ' QUIET
    End Scope
    Scope
        If Branch Then LeftValue = RightValue
        RightValue = LeftValue ' QUIET: the previous copy is conditional.
    End Scope
    Scope
        LeftValue = RightValue
        Scope
            Dim LeftValue As Integer
            RightValue = LeftValue ' QUIET: a distinct compiler binding.
        End Scope
    End Scope

    ' BYREF initialization binds storage rather than copying its current value.
    Scope
        Var ByRef AliasValue = LeftValue
        LeftValue = AliasValue ' QUIET
    End Scope
End Sub

' end of test_assignment_sequences.bas
