' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_misplaced_pointer_alloc.bas
'
' Purpose:
'
'     Exercise compiler-confirmed pointer arithmetic directly applied to
'     allocation results while preserving valid size and pointer expressions.
'
' Responsibilities:
'
'     - cover Allocate, Callocate, Reallocate, and supported pointer casts
'     - distinguish allocation sizing from arithmetic on the returned pointer
'     - document the check's conservative direct-call boundary
'
' This file intentionally does NOT contain:
'
'     - executed allocation or deallocation behavior
'     - a claim that every direct allocation offset is a defect

#lang "fb"

Function CustomBuffer() As Any Ptr
    Return Allocate(64)
End Function

Sub TestMisplacedPointerAllocation()
    Dim As Any Ptr directAllocate = Allocate(64) + 1 ' EXPECT: FBL-PTR-025
    Dim As Any Ptr reversedAllocate = 1 + Allocate(64) ' EXPECT: FBL-PTR-025
    Dim As Any Ptr directCallocate = Callocate(64) + 1 ' EXPECT: FBL-PTR-025
    Dim As UByte Ptr castAllocate = CPtr(UByte Ptr, Allocate(64)) + 1 ' EXPECT: FBL-PTR-025
    Dim As UByte Ptr castKeywordAllocate = Cast(UByte Ptr, Allocate(64)) + 1 ' EXPECT: FBL-PTR-025

    Dim As Any Ptr sourceAllocation = Allocate(128)
    Dim As Any Ptr directReallocate = Reallocate(sourceAllocation, 64) + 1 ' EXPECT: FBL-PTR-025
    Dim As Any Ptr directSubtract = Allocate(64) - 1 ' EXPECT: FBL-PTR-025

    Dim As Any Ptr sizeIncludesExtraByte = Allocate(64 + 1)
    Dim As Any Ptr cursorBase = Allocate(64)
    Dim As Any Ptr cursorAdvance = cursorBase + 1
    Dim As Any Ptr customResult = CustomBuffer() + 1
    Dim As Integer unrelatedIntegerAddition = 64 + 1
End Sub

' end of test_misplaced_pointer_alloc.bas
