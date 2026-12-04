' Project: fb-linter regression tests
' File: test_placement_semantics.bas
' Purpose: Distinguish placement construction from its storage owner cleanup.
' Responsibilities: Missing destruction and automatic/explicit cleanup controls.
' This file intentionally does NOT execute its placement constructions.
#lang "fb"
Type PlacementItem
    text As String
    Declare Destructor()
End Type
Destructor PlacementItem()
End Destructor
Type PlainItem
    value As Integer
End Type
Sub MissingDestruction(ByVal address As Any Ptr)
    Dim p As PlacementItem Ptr = New(address) PlacementItem ' EXPECT: FBL-PTR-023
End Sub
Sub ExplicitDestruction(ByVal address As Any Ptr)
    Dim p As PlacementItem Ptr = New(address) PlacementItem
    p->Destructor()
End Sub
Sub AutomaticStorageDestruction()
    Dim storage As PlacementItem
    Dim p As PlacementItem Ptr = New(@storage) PlacementItem
End Sub
Sub TrivialStorage(ByVal address As Any Ptr)
    Dim p As PlainItem Ptr = New(address) PlainItem
End Sub
Function EscapingStorage(ByVal address As Any Ptr) As PlacementItem Ptr
    Dim p As PlacementItem Ptr = New(address) PlacementItem
    Return p
End Function
Sub UnknownTarget(ByVal address As Any Ptr, ByVal offset As Integer)
    Dim p As PlacementItem Ptr = New(address + offset) PlacementItem
End Sub
' end of test_placement_semantics.bas
