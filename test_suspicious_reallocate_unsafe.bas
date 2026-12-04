'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_suspicious_reallocate_unsafe.bas
'
' Purpose:
'
'     Verify detection of overwriting the only pointer passed to ReAllocate.
'
' Responsibilities:
'
'     - cover simple and nested allocation-size expressions
'
' Ownership:
'
'     The procedures intentionally overwrite the owning pointer. A failed
'     ReAllocate can make the original allocation unreachable; these procedures
'     are compiled for lint regression tests only and are never called.
'
' This file intentionally does NOT contain:
'
'     - runnable application behavior
'

#Lang "fb"

Sub DirectReallocateOverwritesOwner()
    Dim As Any Ptr Buffer
    Dim As Any Ptr NestedBuffer
    Dim As UInteger NewSize = 64

    Buffer = Allocate(16)
    If Buffer = 0 Then Exit Sub

    Buffer = ReAllocate(Buffer, NewSize)
    If Buffer <> 0 Then Deallocate(Buffer)

    NestedBuffer = Allocate(16)
    If NestedBuffer = 0 Then Exit Sub

    NestedBuffer = ReAllocate(NestedBuffer, SizeOf(UInteger) * NewSize)
    If NestedBuffer <> 0 Then Deallocate(NestedBuffer)
End Sub

' end of test_suspicious_reallocate_unsafe.bas
