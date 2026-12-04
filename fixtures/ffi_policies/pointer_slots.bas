' Project: fb-linter pointer representation qualification
' File: pointer_slots.bas
' Purpose: Retain selected pointer slots and intentional partial-copy boundaries.
' Responsibilities: Field, parameter, explicit-alias and known-size controls.
' This file intentionally does NOT dereference copied values or run foreign calls.

#Include Once "crt/string.bi"

Declare Function CopyPointer Cdecl Alias "memcpy" (ByVal Destination As Any Ptr, ByVal Source As Const Any Ptr, ByVal Bytes As UInteger) As Any Ptr

Type Slots
    Source As Long Ptr
    Destination As Single Ptr
End Type

Dim As Slots Pair
CopyPointer @Pair.Destination, @Pair.Source, SizeOf(Any Ptr) ' expect: CopyPointer
CopyPointer @Pair.Destination, @Pair.Source, 1

Private Sub CopyParameters(ByVal Source As Long Ptr, ByVal Destination As Single Ptr)
    CopyPointer @Destination, @Source, SizeOf(Any Ptr) ' expect: CopyPointer
End Sub

Dim As Long Ptr SourcePointer
Dim As Single Ptr DestinationPointer
Dim As UInteger UnknownSize
Dim As Long Ptr Ptr SourceAlias = @SourcePointer
Dim As Single Ptr Ptr DestinationAlias = @DestinationPointer
CopyPointer DestinationAlias, SourceAlias, SizeOf(Any Ptr)
CopyPointer @DestinationPointer, @SourcePointer, UnknownSize
CopyPointer @DestinationPointer, @SourcePointer, 0

Dim As Long Ptr Ptr SourceNested
Dim As Single Ptr Ptr DestinationNested
CopyPointer @DestinationNested, @SourceNested, SizeOf(Any Ptr)

' end of pointer_slots.bas
