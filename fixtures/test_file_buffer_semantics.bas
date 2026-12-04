' Project: fb-linter regression tests
' File: test_file_buffer_semantics.bas
' Purpose: Verify filesystem-sized allocations and empty GET destinations.
' Responsibilities: Actual size calls, descriptor writes and bounded alternatives.
' This file intentionally does NOT run file transfers or large allocations.
#Lang "fb"

Declare Function OtherLof Alias "fb_FileSize" (ByVal unit As Integer) As LongInt
Declare Sub ChangeBuffer(ByRef value As String)

Sub Buffers(ByVal unit As Integer, ByVal condition As Integer)
    Dim As String buffer
    Get #unit, , buffer ' EXPECT: FBL-IO-011
    buffer = ""
    Get #unit, , buffer ' EXPECT: FBL-IO-011
    buffer = Space(16)
    Get #unit, , buffer
    buffer = String(Lof(unit), 0) ' EXPECT: FBL-IO-010
    buffer = Space(Lof(unit)) ' EXPECT: FBL-IO-010
    buffer = WSpace(Lof(unit)) ' EXPECT: FBL-IO-010
    buffer = String(Lof(unit) + 1, "x") ' EXPECT: FBL-IO-010
    buffer = String(Lof(unit) * 0, 0)
    buffer = Space(Lof(unit) And 4095)
    buffer = Space(IIf(Lof(unit) < 4096, Lof(unit), 4096))
    buffer = Space(CUShort(Lof(unit)))
    buffer = Space(OtherLof(unit))
    If condition Then buffer = Space(16)
    Get #unit, , buffer
    Dim As String * 16 fixedBuffer
    Get #unit, , fixedBuffer
    Dim As Integer query = SizeOf(Space(Lof(unit)))
    query = SizeOf(Get(unit, , buffer))
    #If 0
        buffer = Space(Lof(unit))
        Get #unit, , buffer
    #EndIf
End Sub

Sub UnknownBuffer(ByVal unit As Integer)
    Dim As String buffer = ""
    ChangeBuffer(buffer)
    Get #unit, , buffer
End Sub

Sub SwappedBuffer(ByVal unit As Integer)
    Dim As String first = Space(16), second = ""
    Swap first, second
    Get #unit, , second
End Sub

Sub UnreachableBuffer(ByVal unit As Integer)
    Exit Sub
    Dim As String buffer
    Get #unit, , buffer
    buffer = Space(Lof(unit))
End Sub
' end of test_file_buffer_semantics.bas
