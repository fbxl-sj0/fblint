' Project: fb-linter upstream rule qualification
' File: layout_probe.bas
' Purpose: Exercise compiler-owned FreeBASIC UDT layout facts.
' Responsibilities: Provide padded, packed, contiguous and excluded layouts.
' This file intentionally does NOT prescribe ABI-changing rewrites.

Type PaddedRecord
    Prefix As UByte
    Value As LongInt
    Suffix As UByte
End Type

Type PackedRecord Field = 1
    Prefix As UByte
    Value As LongInt
    Suffix As UByte
End Type

Type ContiguousRecord
    First As Long
    Second As Long
End Type

Union OverlappingRecord
    WideValue As LongInt
    Bytes(0 To 7) As UByte
End Union

Type ArrayRecord
    Prefix As UByte
    Values(0 To 1) As Long
End Type

Type BaseRecord
    Prefix As UByte
End Type

Type DerivedRecord Extends BaseRecord
    Value As LongInt
End Type

Dim Shared As PaddedRecord PaddedValue
Dim Shared As PackedRecord PackedValue
Dim Shared As ContiguousRecord ContiguousValue
Dim Shared As OverlappingRecord OverlappingValue
Dim Shared As ArrayRecord ArrayValue
Dim Shared As DerivedRecord DerivedValue

Print Len(PaddedValue), Len(PackedValue), Len(ContiguousValue)

' end of layout_probe.bas
