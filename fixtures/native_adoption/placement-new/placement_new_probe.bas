' Project: fb-linter upstream rule qualification
' File: placement_new_probe.bas
' Purpose: Exercise placement New capacity and alignment boundaries.
' Responsibilities:
'   - Provide direct, offset, field, array and unknown placement targets.
'   - Retain the original four-site acceptance contract.
' This file intentionally does NOT contain:
'   - Runtime dereferences or constructor execution checks.
' Assumptions: FreeBASIC default dialect with the target ABI selected by fbc.
' Targets: Win64, Win32 and Linux schema-27 semantic exports.
' Module API: None; declarations exist only for semantic-model qualification.

Type WideRecord
    Value As LongInt
End Type

Type PackedHolder Field = 1
    Prefix As UByte
    Storage(0 To 7) As UByte
End Type

Sub UnknownTarget(ByVal Place As Any Ptr)
    Dim As WideRecord Ptr ResultValue = New (Place) WideRecord
End Sub

Dim As UByte TinyStorage(0 To 3)
Dim As UByte ExactStorage(0 To 7)
Dim As UByte OffsetStorage(0 To 8)
Dim As LongInt AlignedStorage
Dim As PackedHolder PackedValue

Dim As WideRecord Ptr TooSmall = New (@TinyStorage(0)) WideRecord ' EXPECT: capacity
Dim As WideRecord Ptr ExactFit = New (@ExactStorage(0)) WideRecord ' EXPECT: alignment
Dim As WideRecord Ptr OffsetFit = New (@OffsetStorage(1)) WideRecord ' EXPECT: alignment
Dim As WideRecord Ptr AlignedFit = New (@AlignedStorage) WideRecord ' QUIET: aligned scalar
Dim As WideRecord Ptr MisalignedField = New (@PackedValue.Storage(0)) WideRecord ' EXPECT: alignment

UnknownTarget @ExactStorage(0) ' QUIET: unknown pointer extent

' end of placement_new_probe.bas
