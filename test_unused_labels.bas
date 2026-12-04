' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_unused_labels.bas
'
' Purpose:
'
'     Verify compiler-backed detection of unused FreeBASIC labels.
'
' Responsibilities:
'
'     - cover named labels at routine and statement boundaries
'     - keep referenced labels and ordinary colon statements quiet
'     - preserve the semantic-only behavior of FBL-CF-002
'
' This file intentionally does NOT contain:
'
'     - compiler semantic-model implementation
'     - project-wide label reachability assumptions
'
#lang "fb"

Private Sub CheckNamedLabels()
    GoTo usedLabel
unusedLabel: ' EXPECT: FBL-CF-002 unusedLabel
    Print "not targeted"
usedLabel:
    Print "used"

    GoTo unusedNameButUsedLabel
unusedNameButUsedLabel:
    Print "still targeted"

    Print "statement"
afterStatementLabel: Print "after label" ' EXPECT: FBL-CF-002 afterStatementLabel
    If 1 Then GoTo afterThenLabel
afterThenLabel: Print "after then"
End Sub

Private Sub CheckNonLabelColonStatements()
    Dim ordinaryVariable As Integer: ordinaryVariable = 4
    Print "a colon in text: is not a label"
/'
commentedLabel:
'/
    Print ordinaryVariable
End Sub

CheckNamedLabels()
CheckNonLabelColonStatements()

' end of test_unused_labels.bas
