' Project: fb-linter branch clone qualification
' File: branch_clone_boundaries.bas
' Purpose: Exercise semantic block-arm clones and conservative refusals.
' Responsibilities: Ordering, ElseIf chains, selected calls and AST identity.
' This file intentionally does NOT execute the qualification procedures.
#Lang "fb"

Private Sub RecordValue(ByVal ValueNumber As LongInt)
End Sub

Private Sub RecordOther(ByVal ValueNumber As LongInt)
End Sub

Private Sub ExactSequence(ByVal ConditionValue As Integer)
    Dim FirstValue As LongInt
    Dim SecondValue As LongInt
    If ConditionValue Then
        FirstValue = 1
        SecondValue = FirstValue + 2
    Else ' CLONE: exact-sequence
        FirstValue = 1
        SecondValue = FirstValue + 2
    End If
End Sub

Private Sub NormalizedConstants(ByVal ConditionValue As Integer)
    Dim ResultValue As LongInt
    If ConditionValue Then
        ResultValue = 10
        ResultValue += 1
    Else ' CLONE: normalized-constants
        ResultValue = &hA
        ResultValue += &b1
    End If
End Sub

Private Sub SameCalls(ByVal ConditionValue As Integer)
    If ConditionValue Then
        RecordValue 3
        RecordValue 4
    Else ' CLONE: selected-calls
        RecordValue 3
        RecordValue 4
    End If
End Sub

Private Sub AdjacentElseIf(ByVal Selector As Integer)
    Dim ResultValue As LongInt
    If Selector = 1 Then
        ResultValue = 10
        ResultValue += 1
    ElseIf Selector = 2 Then ' CLONE: adjacent-elseif
        ResultValue = 10
        ResultValue += 1
    Else
        ResultValue = 20
    End If
End Sub

Private Sub NonAdjacentElse(ByVal Selector As Integer)
    Dim ResultValue As LongInt
    If Selector = 1 Then
        ResultValue = 30
    ElseIf Selector = 2 Then
        ResultValue = 40
    Else ' CLONE: non-adjacent-else
        ResultValue = 30
    End If
End Sub

Private Sub ThreeCopies(ByVal Selector As Integer)
    Dim ResultValue As LongInt
    If Selector = 1 Then
        ResultValue = 50
    ElseIf Selector = 2 Then ' CLONE: three-copy-second
        ResultValue = 50
    Else ' CLONE: three-copy-third
        ResultValue = 50
    End If
End Sub

Private Sub SingleBlockStatement(ByVal ConditionValue As Integer)
    Dim ResultValue As LongInt
    If ConditionValue Then
        ResultValue = 60
    Else ' CLONE: single-block
        ResultValue = 60
    End If
End Sub

Private Sub DifferentValue(ByVal ConditionValue As Integer)
    Dim ResultValue As LongInt
    If ConditionValue Then
        ResultValue = 1
    Else
        ResultValue = 2
    End If
End Sub

Private Sub DifferentOrder(ByVal ConditionValue As Integer)
    Dim FirstValue As LongInt
    Dim SecondValue As LongInt
    If ConditionValue Then
        FirstValue = 1
        SecondValue = 2
    Else
        SecondValue = 2
        FirstValue = 1
    End If
End Sub

Private Sub DifferentTarget(ByVal ConditionValue As Integer)
    Dim FirstValue As LongInt
    Dim SecondValue As LongInt
    If ConditionValue Then
        FirstValue = 1
    Else
        SecondValue = 1
    End If
End Sub

Private Sub DifferentOperator(ByVal ConditionValue As Integer)
    Dim ResultValue As LongInt = 4
    If ConditionValue Then
        ResultValue += 1
    Else
        ResultValue -= 1
    End If
End Sub

Private Sub DifferentCall(ByVal ConditionValue As Integer)
    If ConditionValue Then
        RecordValue 1
    Else
        RecordOther 1
    End If
End Sub

Private Sub DifferentArgument(ByVal ConditionValue As Integer)
    If ConditionValue Then
        RecordValue 1
    Else
        RecordValue 2
    End If
End Sub

Private Sub UnequalLength(ByVal ConditionValue As Integer)
    Dim ResultValue As LongInt
    If ConditionValue Then
        ResultValue = 1
        ResultValue += 2
    Else
        ResultValue = 1
    End If
End Sub

Private Sub DeclarationsStayQuiet(ByVal ConditionValue As Integer)
    If ConditionValue Then
        Dim BranchValue As LongInt = 1
    Else
        Dim BranchValue As LongInt = 1
    End If
End Sub

Private Sub TransfersStayQuiet(ByVal ConditionValue As Integer)
    Dim ResultValue As LongInt
    If ConditionValue Then
        ResultValue = 1
        Exit Sub
    Else
        ResultValue = 1
        Exit Sub
    End If
End Sub

Private Sub NestedStructureStaysQuiet(ByVal FirstCondition As Integer, _
    ByVal SecondCondition As Integer)
    Dim ResultValue As LongInt
    If FirstCondition Then
        If SecondCondition Then ResultValue = 1
        ResultValue += 2
    Else
        If SecondCondition Then ResultValue = 1
        ResultValue += 2
    End If
End Sub

Private Sub InlineColonStaysQuiet(ByVal ConditionValue As Integer)
    Dim ResultValue As LongInt
    If ConditionValue Then ResultValue = 1 : ResultValue += 2 Else ResultValue = 1 : ResultValue += 2
End Sub

' Preserve the established inline single-statement boundary.
Dim Shared InlineCondition As Integer
Dim Shared InlineResult As LongInt
If InlineCondition Then InlineResult = 7 Else InlineResult = 7 ' CLONE: inline-regression

' end of branch_clone_boundaries.bas
