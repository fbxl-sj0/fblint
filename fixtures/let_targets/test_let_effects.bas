' Project: fb-linter LET assignment-effect regressions
' File: test_let_effects.bas
' Purpose: Preserve observable effects of overloaded assignment destinations.
' Responsibilities: Duplicate review warnings without automatic rewriting.
' This file intentionally does NOT treat UDT assignments as unused scalar writes.

#Lang "fb"

Type LetPair
    FirstValue As Integer
    SecondValue As Integer
End Type

Type LetReceiver
    AssignedValue As Integer
    AssignmentCount As Integer
    Declare Operator Let(ByVal SourceValue As Integer)
End Type

Operator LetReceiver.Let(ByVal SourceValue As Integer)
    AssignedValue = SourceValue
    AssignmentCount += 1
End Operator

Private Sub CheckObservableAssignments()
    Dim As LetPair SourceValue = (53, 59)
    Dim As LetReceiver Destination
    Let(Destination, Destination) = SourceValue
    Print Destination.AssignedValue; ":"; Destination.AssignmentCount
End Sub

CheckObservableAssignments

' end of test_let_effects.bas
