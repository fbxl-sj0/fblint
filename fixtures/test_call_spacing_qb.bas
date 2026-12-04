' Project: fb-linter call spacing qualification
' File: test_call_spacing_qb.bas
' Purpose: Check native application spacing without changing QB syntax or types.
' Responsibilities: Suffixed declarations, calls, arrays and folded intrinsics.
' This file intentionally does NOT translate QB or change its default integer width.
#lang "qb"
Declare Function Echo% (ByVal value%) ' GAP: Echo%
Dim numbers% (0 To 3), result_value% ' GAP: numbers%
result_value% = Echo% (2) ' GAP: Echo%
result_value% = numbers% (1) ' GAP: numbers%
result_value% = Len ("constant") ' GAP: Len
result_value% = (1 + 2)
Function Echo% (ByVal value%) ' GAP: Echo%
    Echo% = value%
End Function
' end of test_call_spacing_qb.bas
