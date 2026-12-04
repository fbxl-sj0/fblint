' Project: fb-linter regression tests
' File: test_branch_structure_replay.bas
' Purpose: Verify macros below plain If/ElseIf/Else headers and UDT ElseIf tests.
' Responsibilities: Owned replay arms, original sites and retained condition casts.
' This file intentionally does NOT execute parser-only cases or merge UDT tests.
#Lang "fb"
#Define WrapperTruth(Value) ((Value) > 0)

Type WrapperCondition
    Value As Integer
    Declare Operator Cast() As Integer
    Declare Operator Cast() As Boolean
End Type
Operator WrapperCondition.Cast() As Integer
    Return Value
End Operator
Operator WrapperCondition.Cast() As Boolean
    Return False
End Operator

Sub ReplayWrappers(ByVal OuterValue As Integer, ByVal InnerValue As Integer, ByRef Truth As WrapperCondition)
    If OuterValue Then ' EXPECT: 033@If
        If WrapperTruth(InnerValue) Then Print "plain header, expanded child"
    End If
    If OuterValue < 0 Then
        Print "first"
    ElseIf OuterValue Then ' EXPECT: 033@ElseIf
        If WrapperTruth(InnerValue) Then Print "last arm, expanded child"
    End If
    If OuterValue Then
        Print "first"
    Else ' EXPECT: 034@Else
        If WrapperTruth(InnerValue) Then Print "else wrapper, expanded child"
    End If
    If WrapperTruth(OuterValue) Then
        Print "expanded first condition"
    Else ' EXPECT: 034@Else
        If Truth Then Print "selected integer cast is unchanged"
    End If
    If Truth Then
        If InnerValue Then Print "UDT merging needs a separate cast proof"
    End If
End Sub
' end of test_branch_structure_replay.bas
