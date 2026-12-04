/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_large_stack_array_semantic.bas

    Purpose:

        Verify that FBL524 uses compiler-resolved local fixed-array evidence
        including module DIM stored in a compiler-generated constructor.

    Responsibilities:

        * exercise the positive local-array path
        * cover the exact threshold boundary
        * count automatic module DIM and exclude shared and static storage

    This file intentionally does NOT contain:

        * dynamic-array stack estimates
'/

#lang "fb"

Dim moduleArray(0 To 20000) As UByte ' EXPECT: FBL524

Sub CheckStackArrays()
    Dim oversizedArray(0 To 16384) As UByte ' EXPECT: FBL524
    Dim thresholdArray(0 To 16383) As UByte
    Dim oversizedDoubleArray(0 To 2048) As Double ' EXPECT: FBL524
    Dim thresholdDoubleArray(0 To 2047) As Double
    Static staticArray(0 To 20000) As UByte
    Print oversizedArray(0)
    Print thresholdArray(0)
    Print oversizedDoubleArray(0)
    Print thresholdDoubleArray(0)
    Print staticArray(0)
End Sub

Sub CheckRoutineStaticArrayStorage() Static
    Dim routineStaticArray(0 To 20000) As UByte
    Print routineStaticArray(0)
End Sub

/' end of test_large_stack_array_semantic.bas '/
