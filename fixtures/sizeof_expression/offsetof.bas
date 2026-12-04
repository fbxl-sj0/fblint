' Project: fb-linter byte scale controls
' File: offsetof.bas
' Purpose: Probe the compiler's builtin OffsetOf contract and redefinition.
' Responsibilities: Byte offsets in typed pointer arithmetic.
' This file intentionally does NOT execute its pointer values.
Type OffsetRecord
    prefix As UByte
    value As Long
End Type
#Define BYTE_OFFSET(t,f) OffsetOf(t,f)
Sub Cases(ByVal p As Long Ptr, ByVal count As Integer)
    p += OffsetOf(OffsetRecord, value) ' warn-builtin-byte-offset
    p += count * OffsetOf(OffsetRecord, value) ' warn-multiplied-byte-offset
    p += count \ OffsetOf(OffsetRecord, value) ' warn-divided-byte-offset
    p += BYTE_OFFSET(OffsetRecord, value) ' warn-wrapped-builtin-offset
    p += CInt(OffsetOf(OffsetRecord, value)) ' quiet-written-integer-cast
    Dim bytePointer As UByte Ptr
    bytePointer += OffsetOf(OffsetRecord, value) ' quiet-one-byte-pointee
End Sub
#Undef OffsetOf
#Define OffsetOf(t,f) CInt(@Cast(t Ptr, 0)->f)
Sub Redefined(ByVal p As Long Ptr)
    p += OffsetOf(OffsetRecord, value) ' quiet-redefined-user-macro
End Sub
' end of offsetof.bas
