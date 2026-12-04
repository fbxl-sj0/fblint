' Project: fb-linter native byte scale controls
' File: offsetof_qb.bas
' Purpose: Verify the compiler's QB-mode OffsetOf spelling and pointer widths.
' Responsibilities: Original compiler macro binding and user redefinition.
' This file intentionally does NOT dereference its pointer.
#Lang "qb"
Type OffsetRecord
    prefix As Integer
    value As Long
End Type
Dim pointerValue As Long __Ptr
Dim count As Long
pointerValue = pointerValue + __OffsetOf(OffsetRecord, value) ' warn-qb-byte-offset
pointerValue = count * __OffsetOf(OffsetRecord, value) + pointerValue ' warn-qb-multiplied-offset
pointerValue = pointerValue + count \ __OffsetOf(OffsetRecord, value) ' warn-qb-divided-offset
#Undef __OffsetOf
#Ifdef __FB_64BIT__
#Define __OffsetOf(t,f) __CLngInt(@__Cast(t __Ptr, 0)->f)
#Else
#Define __OffsetOf(t,f) CLng(@__Cast(t __Ptr, 0)->f)
#Endif
pointerValue = pointerValue + __OffsetOf(OffsetRecord, value) ' quiet-qb-user-redefinition
' end of offsetof_qb.bas
