' Project: fb-linter hierarchy downcast acceptance
' File: downcast_boundaries.bas
' Purpose: Cover address, reference and checked-boundary cast contexts.
' Responsibilities: Original hierarchy identities and source polymorphism.
' This file intentionally does NOT access an unchecked converted address.

Namespace Family
    Type Root Extends Object
        Declare Virtual Function ReadValue() As Long
    End Type
    Function Root.ReadValue() As Long
        Return 1
    End Function
    Type Child Extends Root
        Value As Long
    End Type
    Type Leaf Extends Child
        Extra As Long
    End Type
    Type RootAlias As Root
    Type ChildAlias As Child
    Type RttiOnly Extends Object
        Value As Long
    End Type
    Type AddsVirtual Extends RttiOnly
        Declare Virtual Function ReadValue() As Long
    End Type
    Function AddsVirtual.ReadValue() As Long
        Return 1
    End Function
End Namespace

Declare Function Obtain() As Family.Root Ptr

Private Sub Boundaries(ByRef Value As Family.Root, ByVal Instance As Family.Root Ptr, _
    ByVal Middle As Family.Child Ptr, ByVal NoVirtual As Family.RttiOnly Ptr)
    Dim As Family.Root Values(0 To 1)
    Dim As Family.Child Ptr ArrayAddress = CPtr(Family.Child Ptr, @Values(0)) ' POLY: CPtr
    Dim As Family.Child Ptr ReferenceAddress = CPtr(Family.Child Ptr, @Value) ' POLY: CPtr
    Dim As Family.Child Ptr ReturnedAddress = CPtr(Family.Child Ptr, Obtain()) ' POLY: CPtr
    Dim ByRef AliasValue As Family.ChildAlias = *CPtr(Family.ChildAlias Ptr, CPtr(Family.RootAlias Ptr, Instance)) ' POLY: CPtr@1
    Dim As Family.Leaf Ptr InheritedVirtual = CPtr(Family.Leaf Ptr, Middle) ' POLY: CPtr
    Dim As Family.AddsVirtual Ptr TargetVirtualOnly = CPtr(Family.AddsVirtual Ptr, NoVirtual) ' DOWN: CPtr
    If Instance <> 0 AndAlso (*Instance Is Family.Child) Then
        Dim As Family.Child Ptr CheckedBoundary = CPtr(Family.Child Ptr, Instance) ' POLY: CPtr
    End If
End Sub

' end of downcast_boundaries.bas
