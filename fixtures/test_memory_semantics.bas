' Project: fb-linter regression fixtures
' File: test_memory_semantics.bas
' Purpose: Observe local raw ownership and released-value reuse.
' Responsibilities: Leaks, stale uses, alias escapes and branch-sensitive releases.
' This file intentionally does NOT execute its unsafe procedures.
#lang "fb"
Sub lost_local()
    Dim p As Any Ptr = Allocate(16)
    Poke Cast(UByte Ptr, p), 1
End Sub
Sub released_unused()
    Dim p As Any Ptr = Allocate(16)
    Deallocate(p)
End Sub
Sub released_twice()
    Dim p As Any Ptr = Callocate(16)
    Deallocate(p)
    Deallocate(p)
    p = 0
End Sub
Sub released_access()
    Dim p As UByte Ptr = Callocate(16)
    Deallocate(p)
    Poke p, 1
End Sub
Sub replaced_value()
    Dim p As Any Ptr = Allocate(16)
    Deallocate(p)
    p = Callocate(16)
    Deallocate(p)
End Sub
Function returned_owner() As Any Ptr
    Dim p As Any Ptr = Allocate(16)
    Return p
End Function
Sub unknown_owner(ByVal p As Any Ptr)
End Sub
Sub passed_owner()
    Dim p As Any Ptr = Allocate(16)
    unknown_owner(p)
End Sub
Sub copied_owner()
    Dim p As Any Ptr = Allocate(16)
    Dim q As Any Ptr = p
    Deallocate(q)
    Deallocate(p)
End Sub
Sub conditional_release(ByVal release_now As Integer)
    Dim p As Any Ptr = Allocate(16)
    If release_now Then Deallocate(p)
End Sub
Namespace UserMemory
    Function Allocate(ByVal bytes As UInteger) As Any Ptr
        Return 0
    End Function
End Namespace
Sub user_named_call()
    Dim p As Any Ptr = UserMemory.Allocate(16)
End Sub
#If 0
Sub inactive_loss()
    Dim p As Any Ptr = Allocate(16)
End Sub
#EndIf
Sub consume_byte(ByVal value As UByte)
End Sub
Sub lost_scalar_read()
    Dim p As UByte Ptr = Callocate(16)
    consume_byte(*p)
End Sub
Sub released_scalar_read()
    Dim p As UByte Ptr = Callocate(16)
    Deallocate(p)
    consume_byte(*p)
End Sub
Sub passed_pointee_address()
    Dim p As Any Ptr Ptr = Callocate(16)
    unknown_owner(*p)
End Sub
' end of test_memory_semantics.bas
