' Project: fb-linter pointer alignment acceptance
' File: alignment_boundaries.bas
' Purpose: Cover nominal aliases, packed layouts and folded source casts.
' Responsibilities: Exact explicit operations without executing their addresses.
' This file intentionally does NOT establish runtime address provenance.

Namespace Layouts
    Type PackedWide Field = 2
        Value As LongInt
    End Type
    Type WidePacking Field = 16
        Value As UByte
    End Type
    Union WideUnion
        Value As Double
        Bytes(0 To 7) As UByte
    End Union
    Type ManagedWide
        Text As String
        Declare Destructor()
    End Type
    Destructor ManagedWide()
    End Destructor
    Type ShortAlias As UShort
    Type ShortPointer As ShortAlias Ptr
End Namespace

Private Sub Boundaries(ByVal Bytes As UByte Ptr, ByVal Packed As Layouts.PackedWide Ptr)
    Dim As Long Ptr FromPacked = CPtr(Long Ptr, Packed) ' ALIGN: CPtr
    Dim As Layouts.WideUnion Ptr ToUnion = CPtr(Layouts.WideUnion Ptr, Bytes) ' ALIGN: CPtr
    Dim As Layouts.ManagedWide Ptr ToManaged = CPtr(Layouts.ManagedWide Ptr, Bytes) ' ALIGN: CPtr
    Dim As Layouts.ShortPointer AliasTarget = CPtr(Layouts.ShortPointer, Bytes) ' ALIGN: CPtr
    Dim As Long Ptr Folded = CPtr(Long Ptr, CPtr(UByte Ptr, 0)) ' ALIGN: CPtr@1
    Dim As Const UByte Ptr ConstInput = Bytes
    Dim As Const Long Ptr ConstResult = CPtr(Const Long Ptr, ConstInput) ' ALIGN: CPtr

    Dim As Layouts.WidePacking Ptr PackingCannotIncrease = CPtr(Layouts.WidePacking Ptr, Bytes)
    Dim As UShort Ptr EqualPacked = CPtr(UShort Ptr, Packed)
    Dim As Long Ptr ExplicitWeaker = CPtr(Long Ptr, CPtr(LongInt Ptr, Bytes)) ' ALIGN: CPtr@2
End Sub

' end of alignment_boundaries.bas
