' Project: fb-linter regression fixtures
' File: test_memory_raw_semantics.bas
' Purpose: Verify selected raw memory operations and their original size queries.
' Responsibilities: Managed targets, ABI aliases and intentional pointer storage.
' This file intentionally does NOT execute its unsafe memory operations.
#lang "fb"
#include once "crt/mem.bi"
Type ManagedRawRecord
    text As String
End Type
Extern "C"
    Declare Function ByteCopy Alias "memcpy" (ByVal destination As Any Ptr, _
        ByVal source As Const Any Ptr, ByVal bytes As UInteger) As Any Ptr
End Extern
Sub raw_memory(ByVal buffer As Long Ptr, ByVal source As Long Ptr)
    Dim managed As ManagedRawRecord
    Clear managed, 0, SizeOf(managed)
    Clear managed, 0, Len(managed)
    MemSet(@managed, 0, SizeOf(managed))
    MemCpy(buffer, source, SizeOf(buffer))
    ByteCopy(buffer, source, 2 * SizeOf(buffer))
    Clear ByVal buffer, 300, 0
    Clear ByVal buffer, 300, SizeOf(Long)
    Clear buffer, 0, SizeOf(buffer)
    MemCpy(@buffer, @source, SizeOf(buffer))
    Dim scalar As Long
    Clear scalar, 0, Len(scalar)
    Clear managed, 0, 0
    Clear ByVal buffer, -1, SizeOf(Long)
    Dim pointers(0 To 3) As Long Ptr
    MemCpy(buffer, source, SizeOf(pointers))
End Sub
Namespace UserRawMemory
    Function MemSet(ByVal destination As Any Ptr, ByVal fill As Long, ByVal bytes As UInteger) As Any Ptr
        Return destination
    End Function
End Namespace
Sub user_named_operation()
    Dim managed As ManagedRawRecord
    UserRawMemory.MemSet(@managed, 0, SizeOf(managed))
End Sub
' end of test_memory_raw_semantics.bas
