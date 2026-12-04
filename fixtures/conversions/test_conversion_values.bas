' Project: fb-linter regression tests
' File: test_conversion_values.bas
' Purpose: Separate exact compiler constants from runtime type domains.
' Responsibilities: Integer boundaries, float precision and deliberate casts.
' This file intentionally does NOT infer values from variable initializers.

#lang "fb"

Sub ConstantConversions()
    Print CByte(-128), CByte(127), CUByte(255)
    Print CByte(-129), CByte(128), CUByte(256)
    Print CUByte(-1), CByte(255u)
    Print CSng(16777216ull), CSng(16777218ull)
    Print CSng(16777217ull)
    Print CDbl(9007199254740992ull), CDbl(9007199254740994ull)
    Print CDbl(9007199254740993ull)
    Print CSng(-9223372036854775808ll)
    Print CSng(2.0), CByte(2.0), CUByte(255.0)
    Print CByte(2.5), CUByte(-1.0), CByte(128.0)
    Print CSng(0.1)
    Print CSng(1.0e300)
    Print CInt(1), CDbl(2.0)
    Const KnownWide As LongInt = 1
    Print CByte(KnownWide)
    Dim RuntimeWide As LongInt = 1
    Print CByte(RuntimeWide)
    Print CByte(1000 - 1000)
    Print CByte(500 + 500)
    Print CLngInt(9223372036854775808.0)
    Print CULngInt(18446744073709551616.0)
    Print CULngInt(18446744073709549568.0)
End Sub

' end of test_conversion_values.bas
