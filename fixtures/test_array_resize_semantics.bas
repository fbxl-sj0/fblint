' Project: fb-linter regression tests
' File: test_array_resize_semantics.bas
' Purpose: Review selected array allocation calls and original upper bounds.
' Responsibilities: Nesting, macros, fields, object arrays and quiet controls.
' This file intentionally does NOT execute allocation fixtures.
#lang "fb"
#define GROW_ARRAY(values, capacity) ReDim Preserve values(0 To (capacity) + 1)
Const OneElement As Integer = 2 - 1

Type ArrayOwner
    values(Any) As Integer
End Type

Type ItemWithDestructor
    value As Integer
    Declare Destructor()
End Type
Destructor ItemWithDestructor()
    value = 0
End Destructor

Sub GrowInOneLoop()
    Dim As Integer values()
    Dim As Integer capacity
    While capacity < 10
        ReDim Preserve values(0 To capacity + OneElement) ' EXPECT: FBL-LOOP-009
        GROW_ARRAY(values, capacity) ' EXPECT: FBL-LOOP-009
        ReDim Preserve values(0 To capacity * 2 + 1)
        ReDim Preserve values(0 To capacity + 2)
        ReDim Preserve values(capacity + 1 To 20)
        Exit While
    Wend
End Sub

Sub NestedResizing()
    Dim As Integer values()
    Dim As Integer capacity
    For outerCounter As Integer = 1 To 4
        Do
            ReDim values(0 To capacity + 2) ' EXPECT: FBL-ARR-008
            ReDim Preserve values(0 To capacity + 1) ' EXPECT: FBL-ARR-008 FBL-LOOP-009
            ReDim Preserve values(0 To (capacity Shl 1) + 1)
            Exit Do
        Loop
    Next
End Sub

Sub MultidimensionalGrowth()
    Dim As Integer values()
    Dim As Integer capacity
    Do
        ReDim Preserve values(0 To capacity + 1, 0 To 2) ' EXPECT: FBL-LOOP-009
        ReDim Preserve values(0 To 2, 0 To capacity + 1) ' EXPECT: FBL-LOOP-009
        Exit Do
    Loop
End Sub

Sub FieldGrowth()
    Dim As ArrayOwner owner
    Dim As Integer capacity
    For counter As Integer = 1 To 4
        ReDim Preserve owner.values(0 To capacity + 1) ' EXPECT: FBL-LOOP-009
    Next
End Sub

Sub ObjectGrowth()
    Dim As ItemWithDestructor values()
    Dim As Integer capacity
    For counter As Integer = 1 To 4
        ReDim Preserve values(0 To capacity + 1) ' EXPECT: FBL-LOOP-009
    Next
End Sub

Sub QuietOutsideLoop()
    Dim As Integer values()
    Dim As Integer capacity
    ReDim Preserve values(0 To capacity + 1)
End Sub
' end of test_array_resize_semantics.bas
