' Project: fb-linter pointer alignment acceptance
' File: pointer_alignment.bas
' Purpose: Mark exact target-layout cast findings independently of model rows.
' Responsibilities: Scalar, enum, UDT, packing, aliases and pointer levels.
' This file intentionally does NOT dereference potentially unaligned addresses.

Type WideValue
    Number As LongInt
End Type
Type PackedValue Field = 1
    Number As LongInt
End Type
Type ByteValue
    Number As UByte
End Type
Type ByteAlias As UByte Ptr
Type WideAlias As WideValue Ptr
Type Callback As Sub()
Enum Colour
    Red
End Enum

Private Sub Probe(ByVal Bytes As UByte Ptr, ByVal Words As UShort Ptr, _
    ByVal Wide As WideValue Ptr, ByVal Packed As PackedValue Ptr, _
    ByVal Erased As Any Ptr, ByVal Levels As UByte Ptr Ptr, _
    ByVal FunctionSlot As Callback Ptr)
    Dim As UShort Ptr First = CPtr(UShort Ptr, Bytes) ' ALIGN: CPtr
    Dim As Long Ptr Second = CPtr(Long Ptr, (Words)) ' ALIGN: CPtr
    Dim As WideValue Ptr Third = CPtr(WideValue Ptr, Bytes) ' ALIGN: CPtr
    Dim As LongInt Ptr Fourth = CPtr(LongInt Ptr, Packed) ' ALIGN: CPtr
    Dim As Colour Ptr Fifth = CPtr(Colour Ptr, Bytes) ' ALIGN: CPtr
    Dim As Const UShort Ptr Sixth = CPtr(Const UShort Ptr, Bytes) ' ALIGN: CPtr
    Dim As LongInt Ptr Seventh = CPtr(LongInt Ptr, FunctionSlot) ' ALIGN32: CPtr
    Dim As LongInt Ptr Eighth = CPtr(LongInt Ptr, Levels) ' ALIGN32: CPtr
    Dim As ByteAlias AliasInput = Bytes
    Dim As WideAlias Ninth = CPtr(WideAlias, AliasInput) ' ALIGN: CPtr
    Dim As LongInt Ptr Tenth = Cast(LongInt Ptr, Bytes) ' ALIGN: Cast

    Dim As UByte Ptr Weaker = CPtr(UByte Ptr, Wide)
    Dim As UByte Ptr Same = CPtr(UByte Ptr, Bytes)
    Dim As UByte Ptr Ptr SameLevels = CPtr(UByte Ptr Ptr, Levels)
    Dim As PackedValue Ptr PackedTarget = CPtr(PackedValue Ptr, Bytes)
    Dim As ByteValue Ptr SmallTarget = CPtr(ByteValue Ptr, Bytes)
    Dim As WideValue Ptr ErasedInput = CPtr(WideValue Ptr, Erased)
    Dim As Any Ptr ErasedOutput = CPtr(Any Ptr, Bytes)
    Dim As WideValue Ptr ErasedChain = CPtr(WideValue Ptr, CPtr(Any Ptr, Bytes))
    Dim As LongInt Ptr IntegerInput = CPtr(LongInt Ptr, 4096)
    Dim As UInteger IntegerOutput = CUInt(Bytes)
    Dim As Callback FunctionOutput = CPtr(Callback, Bytes)
End Sub

' end of pointer_alignment.bas
