' Project: fb-linter regression fixtures
' File: test_c_format_suppressed.bas
' Purpose: Check independent suppression and reporting for each format rule.
' Responsibilities: Narrow per-line suppressions without executing bad calls.
' This file intentionally does NOT suppress other rule families.

#Lang "fb"
#Include Once "crt/stdio.bi"

Sub InspectSuppressedFormats()
    Dim As Long integralValue = 2
    Dim As Double realValue = 1.5
    printf("%d %d", integralValue) ' fblint: disable-line FBL-FMT-004
    printf("%") ' fblint: disable-line FBL-FMT-005
    printf("%Q") ' fblint: disable-line FBL-FMT-006
    printf("%d", realValue) ' fblint: disable-line FBL-FMT-007
End Sub

' end of test_c_format_suppressed.bas
