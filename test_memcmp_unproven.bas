/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_memcmp_unproven.bas

    Purpose:

        Keep byte-buffer comparison separate from logical UDT equality.

    Responsibilities:

        - exercise a valid MemCmp call on byte arrays
        - guard against inferring operand layout from the function name alone

    This file intentionally does NOT contain:

        - a claim about comparing UDT object representations
        - runnable application behavior
'/

#lang "fb"

#Include Once "crt/mem.bi"

Dim As UByte FirstBuffer(0 To 3)
Dim As UByte SecondBuffer(0 To 3)

If memcmp(@FirstBuffer(0), @SecondBuffer(0), SizeOf(FirstBuffer)) = 0 Then
    Print "equal"
End If

' end of test_memcmp_unproven.bas
