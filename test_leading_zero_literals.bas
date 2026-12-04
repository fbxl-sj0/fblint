' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_leading_zero_literals.bas
'
' Purpose:
'
'     Verify conservative detection of padded decimal integer literals.
'
' Responsibilities:
'
'     - distinguish decimal integers from floating and radix-prefixed values
'     - keep literals in strings and comments quiet
'     - verify that leading zeroes do not alter a FreeBASIC value
'
' This file intentionally does NOT contain:
'
'     - automatic source rewriting
'     - assumptions that a leading zero selects octal notation

#lang "deprecated"

Option Escape

Sub CheckLeadingZeroLiterals()
    Dim As Integer integerValue = 0
    Dim As UInteger unsignedValue = 0
    Dim As Double floatingValue = 0
    Dim As UInteger expectedUnsignedValue = 12
    Dim As Double expectedFloatingValue = 12.0
    Dim As Double floatingError

    integerValue = 0012 ' EXPECT: FBL-STYLE-005
    integerValue = 0000 ' EXPECT: FBL-STYLE-005
    unsignedValue = 0012u ' EXPECT: FBL-STYLE-005

    floatingValue = 0012.0
    floatingValue = 0012E0
    floatingValue = 0012D
    integerValue = &O0012
    integerValue = &H0012
    integerValue = &B0010
    integerValue = 0
    integerValue = 1 ' 0013 in this comment is not code.
    Rem 0014 is a comment.
    integerValue = 1 /' 0015 is inside a block comment. '/
    Print "0016 is string text"
    integerValue = 0

    If integerValue <> 0 Then
        End 1
    End If
    If unsignedValue <> expectedUnsignedValue Then
        End 2
    End If
    floatingError = Abs(floatingValue - expectedFloatingValue)
    If floatingError > 0.000001 Then
        End 3
    End If
End Sub

CheckLeadingZeroLiterals()

' end of test_leading_zero_literals.bas
