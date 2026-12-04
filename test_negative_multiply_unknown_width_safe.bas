' Project: FBLint regression tests
' --------------------------------
'
' File: test_negative_multiply_unknown_width_safe.bas
'
' Purpose:
'
'     Verify that compiler-selected Integer storage has a known target width.
'
' Responsibilities:
'
'     - use the accepted model target rather than guess a width from spelling
'
' This file intentionally does NOT contain:
'
'     - fixed-width integer multiplication by -1

#lang "fb"

Sub CheckUnknownTargetWidth(ByVal number As Integer)
    Dim As Integer result = number * -1 ' EXPECT: FBL-NUM-036
    Print result
End Sub

' end of test_negative_multiply_unknown_width_safe.bas
