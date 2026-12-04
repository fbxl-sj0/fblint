/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_fixed_string_append.bas

    Purpose:

        Verify that FBL503 distinguishes fixed buffers from dynamic strings.

    Responsibilities:

        - append to local ZString and WString buffers inside loops
        - append through a ZString pointer parameter
        - reject dynamic-allocation diagnostics for fixed storage

    This file intentionally does NOT contain:

        - a dynamic String append
        - an unbounded destination buffer
'/

#lang "fb"

Sub AppendThroughPointer(ByVal Destination As ZString Ptr)
    For I As Integer = 0 To 3
        *Destination += Chr(Asc("a") + I)
    Next I
End Sub

Sub ExerciseFixedStringAppend()
    Dim As ZString * 32 NarrowText
    Dim As WString * 32 WideText

    For I As Integer = 0 To 3
        NarrowText += Chr(Asc("a") + I)
        WideText += WChr(Asc("a") + I)
    Next I

    AppendThroughPointer(@NarrowText)
End Sub

' end of test_fixed_string_append.bas
