' Project: fb-linter assignment regression
' File: test_assignment_pointer_types.bas
' Purpose: Preserve pointee types when the compiler folds constant addresses.
' Responsibilities: Width, signedness, pointer depth and reciprocal copies.
' This file intentionally does NOT execute any memory access.

#lang "fb"

Sub TypedPointerPlaces()
    *CPtr(Byte Ptr, &H1000) = *CPtr(Long Ptr, &H1000)
    *CPtr(Long Ptr, &H1000) = *CPtr(Long Ptr, &H1000) ' SELF
    *CPtr(Byte Ptr, &H1000) = *CPtr(UByte Ptr, &H1000)
    *CPtr(Long Ptr, &H1000) = *CPtr(LongInt Ptr, &H1000)
    *CPtr(Byte Ptr, &H1000) = *CPtr(Byte Ptr, &H1000) ' SELF
    *CPtr(Byte Ptr Ptr, &H1000) = *CPtr(UByte Ptr Ptr, &H1000)
    *CPtr(Byte Ptr Ptr, &H1000) = *CPtr(Byte Ptr Ptr, &H1000) ' SELF

    Scope
        *CPtr(Byte Ptr, &H1000) = *CPtr(Long Ptr, &H2000)
        *CPtr(Long Ptr, &H2000) = *CPtr(Long Ptr, &H1000)
    End Scope
    Scope
        *CPtr(Long Ptr, &H1000) = *CPtr(Long Ptr, &H2000)
        *CPtr(Long Ptr, &H2000) = *CPtr(Long Ptr, &H1000) ' RECIPROCAL
    End Scope
End Sub

' end of test_assignment_pointer_types.bas
