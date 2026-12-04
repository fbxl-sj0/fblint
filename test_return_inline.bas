/'
    Project: fb-linter
    ------------------

    File: test_return_inline.bas

    Purpose:
        Regression fixture for function return detection after FreeBASIC
        statement separators.

    Responsibilities:
        - exercise `Return value` following `:`
        - exercise `Return value` following an inline `Then`

    This file intentionally does NOT contain:
        - executable test harness code
        - networking or graphics behavior
'/

#lang "fb"

Function ReturnAfterCleanup(ByVal value As Integer) As Integer
    value += 1
    value -= 1: Return value
End Function

Function ReturnAfterThen(ByVal value As Integer) As Integer
    If value >= 0 Then Return value
    Return -value
End Function

' end of test_return_inline.bas
