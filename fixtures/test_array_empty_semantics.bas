' Project: fb-linter regression tests
' File: test_array_empty_semantics.bas
' Purpose: Verify accesses to unallocated and erased local dynamic storage.
' Responsibilities: Reads, writes, strings, safe bound queries and flow barriers.
' This file intentionally does NOT execute unsafe accesses.
#lang "fb"
Declare Sub ChangeOwner(values() As Integer)
#define READ_EMPTY(values) Print values(0)

Sub EmptyAccesses()
    Dim values() As Integer
    Print UBound(values), LBound(values)
    Print values(0) ' EXPECT: FBL-ARR-004
    values(0) = 17 ' EXPECT: FBL-ARR-004
    ReDim values(0 To 2)
    Print values(0)
    Erase values
    Print UBound(values), LBound(values)
    Print values(0) ' EXPECT: FBL-ARR-007
    values(0) += 1 ' EXPECT: FBL-ARR-007
    ReDim values(0 To 2)
    Print values(0)
    Dim names() As String
    ReDim names(0 To 2)
    Erase names
    Print names(0) ' EXPECT: FBL-ARR-007
    Dim macroValues() As Integer
    READ_EMPTY(macroValues) ' EXPECT: FBL-ARR-004
End Sub

Sub QuietControls(argumentValues() As Integer)
    Dim fixedValues(0 To 2) As Integer
    Erase fixedValues
    Print fixedValues(0), UBound(fixedValues)
    Print argumentValues(0)
    Dim unknownValues() As Integer
    ChangeOwner(unknownValues())
    Print unknownValues(0)
    Dim guardedValues() As Integer
    If UBound(guardedValues) >= LBound(guardedValues) Then Print guardedValues(0)
    Dim sizeValues() As Integer
    Print SizeOf(sizeValues(0))
    Dim mergedValues() As Integer
    If Rnd > 0.5 Then ReDim mergedValues(0 To 2)
    Print mergedValues(0)
End Sub
' end of test_array_empty_semantics.bas
