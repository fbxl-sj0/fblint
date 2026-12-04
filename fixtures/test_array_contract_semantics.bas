' Project: fb-linter regression tests
' File: test_array_contract_semantics.bas
' Purpose: Verify fixed descriptors passed to source procedures that resize them.
' Responsibilities: Selected callees, BYDESC bindings and conditional controls.
' This file intentionally does NOT execute incompatible resizing calls.
#lang "fb"
#define RESIZE_FIXED(values) ResizeOwner(values())
Declare Sub ResizeOwner(values() As Integer)

Type ContractContainer
    fixedValues(0 To 2) As Integer
    dynamicValues(Any) As Integer
End Type

Sub ResizeOwner(values() As Integer)
    ReDim values(0 To 3)
End Sub

Sub PreserveOwner(values() As Integer)
    ReDim Preserve values(0 To 3)
End Sub

Sub InspectOwner(values() As Integer)
    Print UBound(values)
End Sub

Sub GuardedOwner(values() As Integer)
    If UBound(values) < 0 Then ReDim values(0 To 3)
End Sub

Sub MatrixOwner(values(Any, Any) As Integer)
    ReDim values(0 To 3, 0 To 3)
End Sub

Sub OverloadedOwner Overload(values() As Integer)
    ReDim values(0 To 3)
End Sub

Sub OverloadedOwner Overload(ByVal scalarValue As Integer)
    Print scalarValue
End Sub

Sub ForwardOwner(values() As Integer)
    ResizeOwner(values())
End Sub

Sub CallArrayOwners()
    Dim fixedValues(0 To 2) As Integer
    ResizeOwner(fixedValues()) ' EXPECT: FBL-ARR-010
    PreserveOwner(fixedValues()) ' EXPECT: FBL-ARR-010
    RESIZE_FIXED(fixedValues) ' EXPECT: FBL-ARR-010
    OverloadedOwner(fixedValues()) ' EXPECT: FBL-ARR-010
    Dim container As ContractContainer
    ResizeOwner(container.fixedValues()) ' EXPECT: FBL-ARR-010
    ResizeOwner(container.dynamicValues())
    Dim matrixValues(0 To 2, 0 To 2) As Integer
    MatrixOwner(matrixValues()) ' EXPECT: FBL-ARR-010
    Dim dynamicValues() As Integer
    ResizeOwner(dynamicValues())
    InspectOwner(fixedValues())
    GuardedOwner(fixedValues())
    OverloadedOwner(17)
    ForwardOwner(fixedValues())
    Dim As Integer fixedArray = 17
    Dim As Integer dynamicArray = fixedArray
    Print dynamicArray
End Sub
' end of test_array_contract_semantics.bas
