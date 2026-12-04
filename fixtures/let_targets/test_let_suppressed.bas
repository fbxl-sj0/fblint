' Project: fb-linter LET suppression regressions
' File: test_let_suppressed.bas
' Purpose: Honor independent rule suppressions at a repeated destination.
' Responsibilities: First-write locations and a later repeat location.
' This file intentionally does NOT suppress the complete file or all rules.

#Lang "fb"

Type LetPair
    FirstValue As Integer
    SecondValue As Integer
End Type

Private Sub CheckSuppressedDestinations()
    Dim As LetPair SourceValue = (61, 67)
    Dim As Integer Unread
    ' Deliberate sink fixture, checked again without honoring suppressions.
    ' fblint: disable-next-line FBL-DATA-008,FBL-ASSIGN-007
    Let(Unread, Unread) = SourceValue
End Sub

CheckSuppressedDestinations

' end of test_let_suppressed.bas
