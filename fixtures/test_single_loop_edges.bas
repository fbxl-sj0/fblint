' Project: fb-linter single iteration qualification
' File: test_single_loop_edges.bas
' Purpose: Exercise full-width arithmetic and counter storage boundaries.
' Responsibilities: Large values, selected steps, macros and escaping storage.
' This file intentionally does NOT execute the deliberately wrapping loops.
#lang "fb"

Dim Shared shared_index As Long

Sub inspect_edges()
    ' SINGLE: For
    For signed_index As LongInt = 9223372036854775806ll To 9223372036854775806ll
        Print signed_index
    Next

    ' SINGLE: For
    For signed_index As LongInt = -9223372036854775807ll To -9223372036854775807ll Step -1
        Print signed_index
    Next

    ' SINGLE: For
    For unsigned_index As ULongInt = 18446744073709551614ull To 18446744073709551614ull
        Print unsigned_index
    Next

    ' SINGLE: For
    For byte_index As UByte = 5 To 5
        Print byte_index
    Next

    For byte_index As Byte = 126 To 126 Step 2
        Print byte_index
    Next

    For byte_index As Byte = -127 To -127 Step -2
        Print byte_index
    Next

    For byte_index As UByte = 254 To 254 Step 2
        Print byte_index
    Next

    For unsigned_index As ULongInt = 18446744073709551614ull To 18446744073709551614ull Step 2
        Print unsigned_index
    Next

    Dim existing_index As Long
    ' SINGLE: For
    For existing_index = 1 To 1
        Print existing_index
    Next

    Dim escaped_index As Long
    Dim escaped_storage As Long Ptr = @escaped_index
    For escaped_index = 1 To 1
        *escaped_storage = 0
    Next

    Dim body_value As Long
    For shared_index = 1 To 1
        body_value = shared_index
    Next

    Dim unknown_step As Long = 1
    For local_index As Long = 1 To 1 Step unknown_step
        Print local_index
    Next
End Sub

#macro BeginSingleLoop(counter_id)
    For counter_id As Long = 1 To 1
#endmacro

' SINGLE: BeginSingleLoop
BeginSingleLoop(macro_index)
    Print macro_index
Next

#define MutateCounter(counter_id) counter_id = counter_id - 1
For macro_index As Long = 1 To 1
    MutateCounter(macro_index)
Next

inspect_edges()
' end of test_single_loop_edges.bas
