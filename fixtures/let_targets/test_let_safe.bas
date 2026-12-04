' Project: fb-linter LET evaluation regressions
' File: test_let_safe.bas
' Purpose: Prove same spellings can designate different evaluated destinations.
' Responsibilities: Moving indices, changing pointers and ByRef call results.
' This file intentionally does NOT expect alias analysis from source spelling.

#Lang "fb"

Type LetTriple
    FirstValue As Integer
    SecondValue As Integer
    ThirdValue As Integer
End Type

Type LetMixed
    FirstValue As Integer
    SecondValue As Integer Ptr
    ThirdValue As Integer
End Type

Dim Shared ReturnedValues(0 To 1) As Integer
Dim Shared ReturnedIndex As Integer

Private Function NextDestination() ByRef As Integer
    Dim As Integer CurrentIndex = ReturnedIndex
    ReturnedIndex += 1
    Return ReturnedValues(CurrentIndex)
End Function

Private Sub CheckEvaluatedDestinations()
    Dim As LetTriple SourceValue = (0, 1, 2)
    Dim As Integer Values(0 To 2), IndexValue
    Let(Values(IndexValue), IndexValue, Values(IndexValue)) = SourceValue
    Print Values(0); ":"; Values(1)

    Dim As Integer FirstStorage, SecondStorage
    Dim As Integer Ptr CurrentPointer = @FirstStorage
    Dim As LetMixed PointerSource = (41, @SecondStorage, 43)
    Let(*CurrentPointer, CurrentPointer, *CurrentPointer) = PointerSource
    Print FirstStorage; ":"; SecondStorage

    Let(NextDestination(), NextDestination()) = SourceValue
    Print ReturnedValues(0); ":"; ReturnedValues(1)
End Sub

CheckEvaluatedDestinations

' end of test_let_safe.bas
