' Project: fb-linter regression fixtures
' File: test_memory_size_semantics.bas
' Purpose: Observe allocation byte sizes and canonical realloc destinations.
' Responsibilities: Original size queries, layouts and ABI runtime controls.
' This file intentionally does NOT execute unsafe allocation procedures.
#lang "fb"
Type BigRecord
    values(0 To 15) As LongInt
End Type
Type ManagedRecord
    text As String
End Type
Type PointerRecord
    first As Any Ptr
    second As Any Ptr
End Type
Sub allocation_sizes()
    Dim tooSmall As BigRecord Ptr = Allocate(8)
    Dim sufficient As BigRecord Ptr = Callocate(16, 8)
    Dim queryTarget As Long Ptr = Allocate(SizeOf(queryTarget))
    Dim proper As Long Ptr = Allocate(SizeOf(Long))
    Dim pointers As Any Ptr Ptr = Allocate(SizeOf(Any Ptr))
    Dim arrayPointers(0 To 3) As Long Ptr
    Dim arrayBlock As Any Ptr = Allocate(SizeOf(arrayPointers))
    Dim managed As ManagedRecord Ptr = Callocate(1, SizeOf(ManagedRecord))
    Dim text As String Ptr = Callocate(1, SizeOf(String))
End Sub
Sub reallocations(ByVal bytes As UInteger)
    Dim p As Any Ptr = Allocate(16)
    p = Reallocate(p, bytes)
    Dim saved As Any Ptr = Reallocate(p, bytes)
    p = Reallocate(p, 0)
    Dim record As PointerRecord
    record.first = Reallocate(record.first, bytes)
    record.first = Reallocate(record.second, bytes)
    Dim managed As ManagedRecord Ptr = Callocate(1, SizeOf(ManagedRecord))
    managed = Reallocate(managed, bytes)
End Sub
Namespace UserMemorySize
    Function Reallocate(ByVal p As Any Ptr, ByVal bytes As UInteger) As Any Ptr
        Return p
    End Function
End Namespace
Sub user_named_call()
    Dim p As Any Ptr
    p = UserMemorySize.Reallocate(p, 16)
End Sub
Sub calloc_item_size()
    Dim item As Long Ptr = Callocate(4, SizeOf(item))
End Sub
' end of test_memory_size_semantics.bas
