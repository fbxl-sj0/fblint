' Project: fb-linter hierarchy downcast acceptance
' File: hierarchy_downcast.bas
' Purpose: Mark original base-to-derived pointer conversions independently.
' Responsibilities: Plain and virtual ancestry, aliases and quiet boundaries.
' This file intentionally does NOT access a pointer after an unchecked cast.

Type PlainBase
    Value As Long
End Type
Type PlainChild Extends PlainBase
    Extra As Long
End Type
Type PlainLeaf Extends PlainChild
    Tail As Long
End Type
Type VirtualBase Extends Object
    Declare Virtual Function ReadValue() As Long
End Type
Function VirtualBase.ReadValue() As Long
    Return 1
End Function
Type VirtualChild Extends VirtualBase
    Extra As Long
End Type
Type VirtualLeaf Extends VirtualChild
    Tail As Long
End Type
Type RootOnly Extends Object
    Value As Long
End Type
Type RootChild Extends RootOnly
    Extra As Long
End Type
Type AliasBase As PlainBase
Type AliasChild As PlainChild

Private Sub Downcasts(ByVal Plain As PlainBase Ptr, ByVal Poly As VirtualBase Ptr, _
    ByVal Child As PlainChild Ptr, ByVal VirtualMiddle As VirtualChild Ptr, _
    ByVal Root As RootOnly Ptr, ByVal Erased As Any Ptr, ByVal Levels As PlainBase Ptr Ptr)
    Dim As PlainChild Ptr First = CPtr(PlainChild Ptr, Plain) ' DOWN: CPtr
    Dim As PlainLeaf Ptr Transitive = CPtr(PlainLeaf Ptr, Plain) ' DOWN: CPtr
    Dim As PlainLeaf Ptr Middle = Cast(PlainLeaf Ptr, Child) ' DOWN: Cast
    Dim As Const PlainChild Ptr Qualified = CPtr(Const PlainChild Ptr, Plain) ' DOWN: CPtr
    Dim As AliasChild Ptr Aliased = CPtr(AliasChild Ptr, CPtr(AliasBase Ptr, Plain)) ' DOWN: CPtr@1
    Dim As VirtualChild Ptr VirtualOne = CPtr(VirtualChild Ptr, Poly) ' POLY: CPtr
    Dim As VirtualLeaf Ptr VirtualTwo = CPtr(VirtualLeaf Ptr, VirtualMiddle) ' POLY: CPtr
    Dim As RootChild Ptr NoVirtual = CPtr(RootChild Ptr, Root) ' DOWN: CPtr
    Dim As PlainChild Ptr TypedNull = CPtr(PlainChild Ptr, CPtr(PlainBase Ptr, 0)) ' DOWN: CPtr@1

    Dim As PlainBase Ptr Upward = CPtr(PlainBase Ptr, Child)
    Dim As PlainChild Ptr Same = CPtr(PlainChild Ptr, Child)
    Dim As PlainChild Ptr UnknownInput = CPtr(PlainChild Ptr, Erased)
    Dim As Any Ptr UnknownOutput = CPtr(Any Ptr, Plain)
    Dim As PlainChild Ptr ErasedBridge = CPtr(PlainChild Ptr, CPtr(Any Ptr, Plain))
    Dim As PlainChild Ptr Ptr OtherLevels = CPtr(PlainChild Ptr Ptr, Levels)
    Dim As UInteger AddressValue = CUInt(Plain)
End Sub

' end of hierarchy_downcast.bas
