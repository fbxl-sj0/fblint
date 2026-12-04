' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_overwritten_assignments.bas
'
' Purpose:
'
'     Verify the compiler-backed check for local assignments that are
'     overwritten before their value is read.
'
' Responsibilities:
'
'     - cover straight-line scalar assignments with arbitrary names
'     - reject conditional, loop, static, array, and unread-local cases
'
' This file intentionally does NOT contain:
'
'     - the regression test harness
'     - production application behavior

#lang "fb"

Private Sub WriteByReference(ByRef value As Integer)
    value = 2
End Sub

Private Sub TestOverwrittenAssignments()
    Dim outputValue As Integer
    outputValue = 1 ' EXPECT: FBL-DATA-006
    outputValue = 2
    Print outputValue
    outputValue = 3 ' EXPECT: FBL-DATA-006
    outputValue = 4
    Print outputValue

    Dim neverRead As Integer
    neverRead = 10
    neverRead = 11

    Dim selfRead As Integer
    selfRead = 20
    selfRead = selfRead * 2
    Print selfRead

    Dim passedByReference As Integer
    passedByReference = 30
    WriteByReference(passedByReference)
    passedByReference = 31
    Print passedByReference

    Dim stableValue As Integer
    stableValue = 40
    Print stableValue
    stableValue = 41
    Print stableValue

    Dim initializedValue As Integer = 50
    initializedValue = 51
    initializedValue = 52
    Print initializedValue
End Sub

Private Sub TestControlFlowIsSkipped(ByVal takeFirst As Boolean)
    Dim branchValue As Integer
    If takeFirst Then
        branchValue = 1
    Else
        branchValue = 2
    End If
    Print branchValue

    Dim loopValue As Integer
    For index As Integer = 0 To 1
        loopValue = index
        loopValue = index + 1
    Next
    Print loopValue
End Sub

Private Sub TestStaticAndArrayLocalsAreSkipped()
    Static storedValue As Integer
    storedValue = 1
    storedValue = 2
    Print storedValue

    Dim items(0 To 1) As Integer
    items(0) = 1
    items(0) = 2
    Print items(0)
End Sub

' end of test_overwritten_assignments.bas
