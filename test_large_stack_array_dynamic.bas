/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_large_stack_array_dynamic.bas

    Purpose:

        Verify that FBL524 does not treat OPTION DYNAMIC arrays as stack arrays.

    Responsibilities:

        * exercise the dynamic-array exclusion with compiler semantics enabled

    This file intentionally does NOT contain:

        * static local-array cases
'/

#lang "fblite"

Option Dynamic

Sub CheckDynamicArray()
    Dim dynamicArray(0 To 20000) As UByte
End Sub

/' end of test_large_stack_array_dynamic.bas '/
