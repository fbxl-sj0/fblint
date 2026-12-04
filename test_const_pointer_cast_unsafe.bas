' Project: FBLint regression tests
' --------------------------------
'
' File: test_const_pointer_cast_unsafe.bas
'
' Purpose:
'
'     Verify that compiler-confirmed pointer constness discards are reported.
'
' Responsibilities:
'
'     - discard pointee constness through an explicit cast
'     - discard pointee constness through an implicit assignment
'
' This file intentionally does NOT contain:
'
'     - runtime pointer access

#lang "fb"

Dim As Const Integer ReadOnlyValue = 7
Dim As Const Integer Ptr ReadOnlyPointer = @ReadOnlyValue
Dim As Integer Ptr WritablePointer

WritablePointer = Cast(Integer Ptr, ReadOnlyPointer)
*Cast(Integer Ptr, @ReadOnlyValue) = 0

' end of test_const_pointer_cast_unsafe.bas
