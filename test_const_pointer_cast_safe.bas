' Project: FBLint regression tests
' --------------------------------
'
' File: test_const_pointer_cast_safe.bas
'
' Purpose:
'
'     Verify that safe const qualification and inert text are not reported.
'
' Responsibilities:
'
'     - add pointee constness to a mutable pointer
'     - keep cast-like text inside strings and comments
'
' This file intentionally does NOT contain:
'
'     - a pointer conversion that discards constness

#lang "fb"

Dim As Integer Value = 7
Dim As Integer Ptr MutablePointer = @Value
Dim As Const Integer Ptr ReadOnlyPointer
Dim As String Example = "CAST(Integer Ptr, ReadOnlyPointer)"

ReadOnlyPointer = MutablePointer
' MutablePointer = Cast(Integer Ptr, ReadOnlyPointer)

' end of test_const_pointer_cast_safe.bas
