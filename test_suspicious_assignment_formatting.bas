' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_suspicious_assignment_formatting.bas
'
' Purpose:
'
'     Verify the FreeBASIC adaptation of suspicious assignment formatting.
'
' Responsibilities:
'
'     - report compact direct assignments followed by unary minus or dereference
'     - leave spaced assignments, comparisons, declarations, and text quiet
'
' This file intentionally does NOT contain:
'
'     - compound-assignment rewrites
'     - runtime test harness logic

#lang "fb"

Sub TestSuspiciousAssignmentFormatting()
    Dim As Integer value = 5
    Dim As Integer magnitude = 2
    Dim As Integer Ptr valuePointer = @value
    Dim As Integer negativeInitializer =-42

    value =- 42 ' EXPECT: FBL-ASSIGN-006
    value =-magnitude ' EXPECT: FBL-ASSIGN-006
    value =*valuePointer ' EXPECT: FBL-ASSIGN-006

    magnitude += 1: value =-magnitude ' EXPECT: FBL-ASSIGN-006

    value = -42
    value = *valuePointer
    value = ( -magnitude )
    If value =- magnitude Then
        Print "The comparison is not an assignment."
    End If
    Print "=- and =* in this string are not code."
    value -= magnitude
    value *= magnitude
    Print negativeInitializer
End Sub

' end of test_suspicious_assignment_formatting.bas
