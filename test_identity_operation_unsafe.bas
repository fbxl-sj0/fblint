' Project: FBLint regression tests
' --------------------------------
'
' File: test_identity_operation_unsafe.bas
'
' Purpose:
'
'     Cover simple identity operations on built-in integer variables.
'
' Responsibilities:
'
'     - test zero and one identities with compiler-resolved fixed-width types
'
' This file intentionally does NOT contain:
'
'     - expressions that rely on promotion or overloaded operators

#lang "fb"

Sub CheckIntegerIdentity(ByVal count As Long, ByVal extended As LongInt, _
    ByVal targetSized As Integer)
    Dim As Long addZero = count + 0
    Dim As Long leftAddZero = 0 + count
    Dim As Long subtractZero = count - 0
    Dim As Long multiplyOne = count * 1
    Dim As Long leftMultiplyOne = 1 * count
    Dim As Long integerDivideOne = count \ 1
    Dim As LongInt extendedAddZero = extended + 0
    Dim As Integer targetSizedAddZero = targetSized + 0

    Print addZero, leftAddZero, subtractZero
    Print multiplyOne, leftMultiplyOne, integerDivideOne
    Print extendedAddZero, targetSizedAddZero
End Sub

' end of test_identity_operation_unsafe.bas
