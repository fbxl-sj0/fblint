' Project: fb-linter regression tests
' File: test_array_storage_semantics.bas
' Purpose: Verify compiler-selected resize shapes and observed population.
' Responsibilities: Constants, dimensions, macros, writes and flow barriers.
' This file intentionally does NOT execute resizes or unsafe element accesses.
#lang "fb"

#define PRESERVE_SHAPE(arrayValue) ReDim Preserve arrayValue(6 To 10)
Const initialLower = 5
Const initialUpper = 8
Declare Sub OtherOwner(values() As Integer)

Sub ShapeChanges()
    Dim values() As Integer
    ReDim values(initialLower To initialUpper)
    ReDim Preserve values(6 To 10) ' EXPECT: FBL-ARR-002
    ReDim Preserve values(6 To 12)
    Dim secondValues() As Integer
    ReDim secondValues(5 To 8)
    PRESERVE_SHAPE(secondValues) ' EXPECT: FBL-ARR-002
    Dim grid() As Integer
    ReDim grid(1 To 2, 1 To 2)
    ReDim Preserve grid(1 To 3, 1 To 3) ' EXPECT: FBL-ARR-003
    ReDim Preserve grid(1 To 4, 1 To 3)
    ReDim Preserve grid(1 To 2, 1 To 3)
    ReDim Preserve grid(0 To 2, 0 To 3) ' EXPECT: FBL-ARR-002
End Sub

Sub Population()
    Dim values() As Integer
    ReDim values(0 To 2)
    values(0) = 17
    ReDim values(0 To 5) ' EXPECT: FBL-ARR-009
    ReDim values(0 To 8)
    values(0) = 23
    ReDim Preserve values(0 To 10)
    Dim fieldValues() As Integer
    ReDim fieldValues(0 To 2)
    fieldValues(1) += 1
    ReDim fieldValues(0 To 5) ' EXPECT: FBL-ARR-009
End Sub

Sub FlowBarriers()
    Dim values() As Integer
    ReDim values(5 To 8)
    OtherOwner(values())
    ReDim Preserve values(6 To 10)
    Dim guarded() As Integer
    ReDim guarded(5 To 8)
    If Rnd > 0.5 Then ReDim guarded(6 To 8)
    ReDim Preserve guarded(6 To 10)
    Dim erased() As Integer
    ReDim erased(0 To 2)
    erased(0) = 17
    Erase erased
    ReDim erased(0 To 5)
    Dim unknownBounds() As Integer
    ReDim unknownBounds(0 To CInt(Rnd * 10) + 5)
    ReDim Preserve unknownBounds(1 To 10)
End Sub

' end of test_array_storage_semantics.bas
