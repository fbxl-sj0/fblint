' Project: fb-linter temporary aggregate assignment
' File: temporary_assignment_edges.bas
' Purpose: Exercise nested storage, offsets, casts, properties and overloaded stores.
' Responsibilities: Independent positive sites and adjusted/reference exclusions.
' This file intentionally does NOT execute its pointer subjects.
#lang "fb"

Type LeafValue
    FirstValue As Long
    LastValue As Long
End Type

Type OuterValue
    PaddingValue As Long
    NestedValue As LeafValue
    Items(1 To 2, -1 To 1) As Long
    AddressValue As LeafValue Ptr
End Type

Type UnionValue Field = 1
    Union
        WholeValue As Long
        LowValue As Short
    End Union
End Type

Type StoreProxy
    AddressValue As Long Ptr
    Declare Operator Let(ByVal NewValue As Long)
End Type

Operator StoreProxy.Let(ByVal NewValue As Long)
    *AddressValue = NewValue
End Operator

Type ProxyContainer
    ProxyValue As StoreProxy
End Type

Type PropertyContainer
    BackingValue As Long
    Declare Property Value() ByRef As Long
    Declare Property Value(ByVal NewValue As Long)
End Type

Property PropertyContainer.Value() ByRef As Long
    Return BackingValue
End Property

Property PropertyContainer.Value(ByVal NewValue As Long)
    BackingValue = NewValue
End Property

Dim Shared As LeafValue SharedLeaf
Dim Shared As Long SharedNumber

Private Function ReturnedPointer() As LeafValue Ptr
    Return @SharedLeaf
End Function

Sub NestedStorage(ByVal RowIndex As Long, ByVal ColumnIndex As Long)
    Type<OuterValue>(0, Type<LeafValue>(1, 2), {{1, 2, 3}, {4, 5, 6}}, @SharedLeaf).NestedValue.LastValue = 9 ' TEMP: Type<
    Type<OuterValue>(0, Type<LeafValue>(1, 2), {{1, 2, 3}, {4, 5, 6}}, @SharedLeaf).Items(2, 1) = 9 ' TEMP: Type<
    Type<OuterValue>(0, Type<LeafValue>(1, 2), {{1, 2, 3}, {4, 5, 6}}, @SharedLeaf).Items(RowIndex, ColumnIndex) = 9 ' TEMP: Type<
    Type<OuterValue>(0, Type<LeafValue>(1, 2), {{1, 2, 3}, {4, 5, 6}}, @SharedLeaf).AddressValue = 0 ' TEMP: Type<
    Type<UnionValue>(1).LowValue = 2 ' TEMP: Type<
    Type<OuterValue>(0, Type<LeafValue>(1, 2), {{1, 2, 3}, {4, 5, 6}}, @SharedLeaf).AddressValue->LastValue = 9
    ReturnedPointer()->LastValue = 9
End Sub

Sub AdjustedStores()
    Type<ProxyContainer>(Type<StoreProxy>(@SharedNumber)).ProxyValue = 9
    Type<PropertyContainer>(1).Value = 9
End Sub

' end of temporary_assignment_edges.bas
