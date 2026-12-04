' Project: fb-linter regression tests
' File: test_array_base_semantics.bas
' Purpose: Verify actual traversal origins against fixed lower bounds.
' Responsibilities: Bound-query identity, counter stability, offsets and macros.
' This file intentionally does NOT execute out-of-range accesses.
#lang "fb"
#define UPPER_OF(values) UBound(values)
Declare Sub ChangeCounter(ByRef counterValue As Integer)

Sub TraversalOrigins()
    Dim oneBased(1 To 3) As Integer
    For index As Integer = 0 To UPPER_OF(oneBased)
        Print oneBased(index) ' EXPECT: FBL-ARR-005
    Next
    Dim zeroBased(0 To 3) As Integer
    For index As Integer = 1 To UBound(zeroBased)
        Print zeroBased(index) ' EXPECT: FBL-ARR-006
    Next
    Dim negativeBased(-2 To 3) As Integer
    For index As Integer = 0 To UBound(negativeBased)
        Print negativeBased(index) ' EXPECT: FBL-ARR-005
    Next
    Dim otherBased(5 To 8) As Integer
    For index As Integer = 1 To UBound(otherBased)
        Print otherBased(index) ' EXPECT: FBL-ARR-006
    Next
    Dim matrixValues(0 To 2, 5 To 8) As Integer
    For index As Integer = 1 To UBound(matrixValues, 2)
        Print matrixValues(0, index) ' EXPECT: FBL-ARR-006
    Next
End Sub

Sub QuietTraversals(dynamicValues() As Integer)
    Dim zeroBased(0 To 3) As Integer
    Dim oneBased(1 To 3) As Integer
    For index As Integer = 0 To UBound(zeroBased)
        Print zeroBased(index)
    Next
    For index As Integer = 1 To UBound(oneBased)
        Print oneBased(index)
    Next
    For index As Integer = 0 To UBound(oneBased) - 1
        Print oneBased(index + 1)
    Next
    For index As Integer = 1 To UBound(zeroBased)
        Print oneBased(index)
    Next
    For index As Integer = 0 To UBound(oneBased)
        ChangeCounter(index)
        Print oneBased(index)
    Next
    For index As Integer = 0 To UBound(oneBased)
        If index >= LBound(oneBased) Then Print oneBased(index)
    Next
    For index As Integer = 0 To UBound(oneBased)
        Print SizeOf(oneBased(index))
    Next
    For index As Integer = 0 To UBound(oneBased)
        Print index
    Next
    For index As Integer = 1 To UBound(dynamicValues)
        Print dynamicValues(index)
    Next
    Dim wideValues(0 To 300) As Integer
    For index As Integer = 1 To UBound(wideValues)
        Print wideValues(CByte(index))
    Next
End Sub
' end of test_array_base_semantics.bas
