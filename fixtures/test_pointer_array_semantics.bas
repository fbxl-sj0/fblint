' Project: fb-linter semantic fixtures
' File: test_pointer_array_semantics.bas
' Purpose: Review compiler-owned allocation capacities and indexed access.
' Responsibilities: Element widths, signed indexes, aliases and quiet boundaries.
' This file intentionally does NOT execute unsafe pointer operations.
#lang "fb"
Type BufferItem As Long
Declare Sub UnknownOwner(ByRef value As Long Ptr)
Declare Function UnknownRead(ByVal value As Long) As Long

Sub ArrayBounds()
    Dim As BufferItem Ptr values = Allocate(4 * SizeOf(BufferItem))
    values[0] = 0
    Print values[3]
    Print values[4]
    Print values[-1]
    Print SizeOf(values[4])
    Print SizeOf(UnknownRead(values[4]))
    ' No allocation address escapes this owner.
    Deallocate(values)
End Sub

Sub AddressOnly()
    Dim As BufferItem Ptr values = Allocate(4 * SizeOf(BufferItem))
    Dim As BufferItem Ptr endAddress = @values[4]
    Deallocate(values)
End Sub

Sub ClearedBounds()
    Dim As Long Ptr values = Callocate(3, SizeOf(Long))
    Print values[2]
    Print values[3]
    Deallocate(values)
End Sub

Sub NewBounds()
    Dim As Long Ptr values = New Long[2]
    Print values[1]
    Print values[2]
    Delete[] values
End Sub

Sub PartialElement()
    Dim As Long Ptr values = Allocate(SizeOf(Long) + 1)
    Print values[1]
    Deallocate(values)
End Sub

Sub ChangedPointer()
    Dim As Long Ptr values = Allocate(4 * SizeOf(Long))
    values += 1
    Print values[4]
    Deallocate(values)
End Sub

Sub EscapedPointer()
    Dim As Long Ptr values = Allocate(4 * SizeOf(Long))
    UnknownOwner(values)
    Print values[4]
    Deallocate(values)
End Sub

Sub UnknownCount(ByVal countValue As UInteger)
    Dim As Long Ptr values = Allocate(countValue * SizeOf(Long))
    Print values[4]
    Deallocate(values)
End Sub

Sub FixedBounds()
    Dim As Long values(0 To 3)
    Print values(3)
End Sub

Sub WriteBounds()
    Dim As Long Ptr values = Callocate(2, SizeOf(Long))
    values[2] = 1
    values[-1] = 1
    Deallocate(values)
End Sub
#If 0
    Print missingValue[999]
#EndIf

Type BoundsCell
    value As Long
End Type
Sub RecordBounds()
    Dim As BoundsCell Ptr values = Allocate(2 * SizeOf(BoundsCell))
    values[1].value = 1
    Print values[2].value
    Print SizeOf(values[2].value)
    Deallocate(values)
End Sub
' end of test_pointer_array_semantics.bas
