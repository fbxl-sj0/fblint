' Project: fb-linter assignment regressions
' File: test_assignment_grouped.bas
' Purpose: Preserve intrinsic indexing when its receiver is parenthesized.
' Responsibilities: Pointer fields, dereferences and narrow/wide strings.
' This file intentionally does NOT execute pointer or string accesses.

#lang "fb"

Type NodeValue
    Scalar As Integer
End Type

Sub CheckGroupedPlaces()
    Dim RecordData As NodeValue
    Dim PointerRecord As NodeValue Ptr = @RecordData
    Dim IntegerValues(0 To 1) As Integer
    Dim PointerValues As Integer Ptr = @IntegerValues(0)
    Dim FixedNarrow As ZString * 8
    Dim FixedWide As WString * 8

    (PointerRecord)->Scalar = (PointerRecord)->Scalar
    (*PointerRecord).Scalar = (*PointerRecord).Scalar
    (PointerValues)[0] = (PointerValues)[0]
    (FixedNarrow)[0] = (FixedNarrow)[0]
    (FixedWide)[0] = (FixedWide)[0]
End Sub

' end of test_assignment_grouped.bas
