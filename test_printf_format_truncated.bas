' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_printf_format_truncated.bas
'
' Purpose:
'
'     Verify detection of incomplete C printf conversions only when the
'     compiler resolves a direct call to a supported CRT stdio procedure.
'
' Responsibilities:
'
'     - cover truncated flags, widths, precision, and length modifiers
'     - reject valid, target-specific, positional, and user-defined cases
'
' This file intentionally does NOT contain:
'
'     - execution-time formatting assertions
'     - tests for dynamic format strings

#lang "fb"
#Include Once "crt/stdio.bi"

Namespace Custom
    Function printf(ByRef formatText As String) As Integer
        Return Len(formatText)
    End Function
End Namespace

Sub TestTruncatedPrintfFormats()
    printf("trailing percent %") ' EXPECT: FBL-FMT-005
    printf("trailing flag %-") ' EXPECT: FBL-FMT-005
    printf("trailing width %12") ' EXPECT: FBL-FMT-005
    printf("trailing precision %.3") ' EXPECT: FBL-FMT-005
    printf("trailing length %ll") ' EXPECT: FBL-FMT-005
    printf("trailing width star %*") ' EXPECT: FBL-FMT-005
    printf("trailing precision star %.*") ' EXPECT: FBL-FMT-005
    printf("unsupported then truncated %q %") ' EXPECT: FBL-FMT-005

    printf("escaped percent %%")
    printf("complete integer %d", 42)
    printf("unsupported conversion %Q", 42)
    printf("target-specific conversion %m")
    printf("positional then trailing %2$d %", 42, 7) ' EXPECT: FBL-FMT-005

    Dim formatText As String = "dynamic %"
    printf(formatText)
    Print Custom.printf("user-defined %")
End Sub

' end of test_printf_format_truncated.bas
