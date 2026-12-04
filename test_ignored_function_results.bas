' Project: FBLint regression tests
' --------------------------------
'
' File: test_ignored_function_results.bas
'
' Purpose:
'
'     Verify that compiler AST context distinguishes discarded function
'     results from values consumed by an assignment or another call.
'
' Responsibilities:
'
'     - include one function called only as a statement
'     - include functions whose return values are consumed
'
' This file intentionally does NOT contain:
'
'     - project-wide or cross-translation-unit call analysis
'     - indirect procedure calls

#lang "fb"

Private Function IgnoredResult() As Integer ' EXPECT: FBL-DATA-005
    Return 1
End Function

Private Function AssignedResult() As Integer
    Return 2
End Function

Private Function ArgumentResult() As Integer
    Return 3
End Function

Private Function ComparedResult() As Integer
    Return 4
End Function

Private Function MixedResult() As Integer
    Return 5
End Function

Private Function AddressTakenResult() As Integer
    Return 6
End Function

Private Function IncludedResult() As Integer
    Return 7
End Function

Private Sub ConsumeValue(ByVal value As Integer)
End Sub

Private Sub ExerciseCalls()
    IgnoredResult(): IgnoredResult()
    Dim As Integer value = AssignedResult()
    ConsumeValue(ArgumentResult())
    If ComparedResult() > 0 Then
        Print value
    End If
    MixedResult()
    value = MixedResult()
    IncludedResult()
End Sub

Dim As Any Ptr functionAddress = ProcPtr(AddressTakenResult)

#include "fixtures/test_ignored_function_results.bi"

' end of test_ignored_function_results.bas
