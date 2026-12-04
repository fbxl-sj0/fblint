/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_array_oob_unsafe.bas

    Purpose:

        Verify that FBLint catches constant indexes outside explicitly
        declared module-level and local array bounds.

    Responsibilities:

        - exercise low- and high-bound violations at both scopes
        - detect an out-of-range dimension when another index is variable
        - keep malformed-rank indexing in its compiler-rejection fixture
        - keep valid boundary accesses and fixed-array erase beside unsafe cases

    This file intentionally does NOT contain:

        - dynamic arrays
        - array-bound checks from compiler command-line options
'/

#lang "fb"

Dim values(-2 To 2) As Integer

Print values(-3)
Print values(3)
Print values(-2)
Print values(2)

Dim erasedValues(0 To 2) As Integer
Erase erasedValues
Print erasedValues(3)

Dim mixedValues(-1 To 1, 1 To 3) As Integer
Dim As Integer mixedIndex = 1
Print mixedValues(2, mixedIndex)
Print mixedValues(mixedIndex, 4)

Sub CheckLocalTypeFirstBounds()
    Dim As Integer localValues(0 To 2)
    Print localValues(3)
End Sub

/' end of test_array_oob_unsafe.bas '/
