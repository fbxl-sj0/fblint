' Project: fb-linter upstream rule qualification
' File: bitwise_pointer_cast_probe.bas
' Purpose: Exercise byte copies that reinterpret pointer object values.
' Responsibilities: Provide double-pointer matches and typed quiet controls.
' This file intentionally does NOT dereference copied pointer values.

#Include Once "crt/string.bi"

Dim As Long Ptr SourcePointer
Dim As Single Ptr TargetPointer
Dim As Long SourceInteger
Dim As Long TargetInteger
Dim As ULongInt DynamicCount

memcpy @TargetPointer, @SourcePointer, SizeOf(SourcePointer)
memcpy TargetPointer, SourcePointer, SizeOf(Long)
memcpy @TargetPointer, @SourceInteger, SizeOf(SourceInteger)
memcpy @TargetInteger, @SourcePointer, SizeOf(TargetInteger)
memcpy @TargetPointer, @SourcePointer, 1
memcpy @TargetPointer, @SourcePointer, DynamicCount

' end of bitwise_pointer_cast_probe.bas
