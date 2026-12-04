'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_bool_duplicate_conditions.bas
'
' Purpose:
'
'     Exercise compiler-backed duplicate ElseIf condition analysis.
'
' Responsibilities:
'
'     - detect repeated scalar comparisons and identical resolved calls
'     - skip changed calls, globals, overloaded comparisons, and continuations
'
' This file intentionally does NOT contain:
'
'     - module-scope runtime behavior
'     - diagnostic suppressions
'
#lang "fb"

Dim Shared As Integer SharedStageValue

Type StageToken
    value As Integer
End Type

Function NextComparisonValue(ByRef counter As Integer) As Integer
    counter += 1
    Return counter
End Function

Operator = (ByRef leftValue As StageToken, _
    ByVal rightValue As Integer) As Boolean
    Return leftValue.value = rightValue
End Operator

Sub DuplicateStableComparison(ByVal stageValue As Integer)
    If stageValue = 1 Then
        stageValue += 10
    ElseIf stageValue = 1 Then ' EXPECT: FBL-BOOL-008
        stageValue += 20
    End If
End Sub

Sub SkipRepeatedCalls(ByRef counter As Integer)
    If NextComparisonValue(counter) = 1 Then
        counter += 10
    ElseIf NextComparisonValue(counter) = 1 Then ' EXPECT: FBL-BOOL-025
        counter += 20
    End If
End Sub

Sub SkipChangedCallResult(ByRef counter As Integer)
    If NextComparisonValue(counter) = 1 Then
        counter += 10
    ElseIf NextComparisonValue(counter) = 2 Then
        counter += 20
    End If
End Sub

Sub SkipGlobalComparison()
    If SharedStageValue = 1 Then
        SharedStageValue += 10
    ElseIf SharedStageValue = 1 Then
        SharedStageValue += 20
    End If
End Sub

Sub SkipOverloadedComparison(ByVal stageValue As StageToken)
    If stageValue = 1 Then
        Print "first"
    ElseIf stageValue = 1 Then
        Print "second"
    End If
End Sub

' end of test_bool_duplicate_conditions.bas
