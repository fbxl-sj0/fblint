'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_suspicious_reallocate_safe.bas
'
' Purpose:
'
'     Keep safe ReAllocate ownership and same-named member calls out of FBL802.
'
' Responsibilities:
'
'     - preserve the original pointer through a temporary result
'     - cover zero-size reallocation as explicit deallocation
'     - distinguish a user-defined member call from the intrinsic
'
' This file intentionally does NOT contain:
'
'     - a direct overwrite of the pointer passed to ReAllocate
'

#Lang "fb"

Type CustomAllocator
    Marker As Integer
    Declare Function ReAllocate(ByVal ExistingPointer As Any Ptr, _
        ByVal NewSize As UInteger) As Any Ptr
End Type

Function CustomAllocator.ReAllocate(ByVal ExistingPointer As Any Ptr, _
    ByVal NewSize As UInteger) As Any Ptr
    Return ExistingPointer
End Function

Sub PreserveReallocateOwnership()
    Dim As Any Ptr Buffer
    Dim As Any Ptr ResizedBuffer
    Dim As CustomAllocator Allocator
    Dim As UInteger NewSize = 64

    Buffer = Allocate(16)
    If Buffer = 0 Then Exit Sub

    ResizedBuffer = ReAllocate(Buffer, NewSize)
    If ResizedBuffer <> 0 Then Buffer = ResizedBuffer
    Deallocate(Buffer)
    Buffer = 0

    Buffer = Allocate(16)
    If Buffer = 0 Then Exit Sub
    Buffer = ReAllocate(Buffer, 0)

    Buffer = Allocate(16)
    If Buffer = 0 Then Exit Sub
    Buffer = Allocator.ReAllocate(Buffer, NewSize)
    If Buffer <> 0 Then Deallocate(Buffer)
End Sub

' end of test_suspicious_reallocate_safe.bas
