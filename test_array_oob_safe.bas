/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_array_oob_safe.bas

    Purpose:

        Verify that fixed-array constant-index analysis respects array
        identity, local shadowing, and declared boundaries.

    Responsibilities:

        - exercise valid inclusive array boundaries
        - keep variable indexes safe when all constant dimensions are valid
        - exercise same-named local and dynamic arrays after redimensioning
        - keep array-parameter bounds separate from module-array bounds
        - exercise an array field beside a same-named module array

    This file intentionally does NOT contain:

        - constant indexing outside the selected array's bounds
'/

#lang "fb"

Type ValueBox
    values(0 To 5) As Integer
End Type

Dim values(0 To 2) As Integer
Dim box As ValueBox
Dim mixedValues(-1 To 1, 1 To 3) As Integer
Dim As Integer mixedIndex = 1

Function ReadLocalFixed() As Integer
    Dim values(0 To 10) As Integer
    Return values(10)
End Function

Function ReadLocalTypeFirst() As Integer
    Dim As Integer values(0 To 10)
    Return values(10)
End Function

Function ReadLocalDynamic() As Integer
    Dim values() As Integer
    ReDim values(-5 To 5) As Integer
    Return values(5)
End Function

Function ReadDynamicAfterErase() As Integer
    Dim erasedValues() As Integer
    ReDim erasedValues(0 To 2) As Integer
    Erase erasedValues
    ReDim erasedValues(0 To 10) As Integer
    Return erasedValues(10)
End Function

Function ReadArrayParameter(values() As Integer) As Integer
    Return values(10)
End Function

Function ReadArrayParameterTest() As Integer
    Dim parameterValues(0 To 10) As Integer
    Return ReadArrayParameter(parameterValues())
End Function

Print values(0)
Print values(2)
Print mixedValues(1, mixedIndex)
Print mixedValues(mixedIndex, 3)
Print box.values(5)
Print ReadLocalFixed()
Print ReadLocalTypeFirst()
Print ReadLocalDynamic()
Print ReadDynamicAfterErase()
Print ReadArrayParameterTest()

/' end of test_array_oob_safe.bas '/
