' Project: fb-linter LET destination regressions
' File: test_let_targets.bas
' Purpose: Exercise repeated destinations and same-named distinct fields.
' Responsibilities: Real compiler bindings and observable assignment order.
' This file intentionally does NOT depend on linter fixture-name heuristics.

#Lang "fb"

Type LetTriple
    FirstValue As Integer
    SecondValue As Integer
    ThirdValue As Integer
End Type

Namespace LetStorage
    Dim Shared Destination As Integer
End Namespace

Private Sub CheckDestinations()
    Dim As LetTriple SourceValue = (11, 17, 23)
    Dim As LetTriple LeftObject, RightObject
    Dim As Integer Destination, OtherDestination
    Dim As Integer Values(0 To 2)

    Let(Destination, Destination, Destination) = SourceValue ' EXPECT-DUP: 2=1,3=1
    Print Destination
    Let(Destination, , Destination) = SourceValue ' EXPECT-DUP: 3=1
    Print Destination
    Let(LeftObject.FirstValue, LeftObject.SecondValue, LeftObject.FirstValue) = SourceValue ' EXPECT-DUP: 3=1
    Print LeftObject.FirstValue; ":"; LeftObject.SecondValue
    Let(LeftObject.FirstValue, RightObject.FirstValue, OtherDestination) = SourceValue
    Print LeftObject.FirstValue; ":"; RightObject.FirstValue; ":"; OtherDestination
    Let(LetStorage.Destination, LetStorage.Destination) = SourceValue ' EXPECT-DUP: 2=1
    Print LetStorage.Destination
    Let(Values(0), Values(0)) = SourceValue
    Print Values(0)
End Sub

CheckDestinations

' end of test_let_targets.bas
