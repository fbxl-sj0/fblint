' Project: fb-linter regression fixtures
' File: test_c_format_win64.bas
' Purpose: Prove that C format checking follows the compiler's 64-bit ABI.
' Responsibilities: Native INTEGER, pointer-size modifiers and star widths.
' This file intentionally does NOT execute mismatched varargs calls.

#Lang "fb"
#Cmdline "-target win64"
#Include Once "crt/stdio.bi"

Sub InspectWin64Formats()
    Dim As Integer nativeValue = 5
    Dim As Long cIntValue = 3
    Dim As Single fractionValue = 1.5
    printf("%d", nativeValue) ' EXPECT: FBL-FMT-007
    printf("%*d", nativeValue, cIntValue) ' EXPECT: FBL-FMT-007
    printf("%d", nativeValue + 1) ' EXPECT: FBL-FMT-007
    printf("%ld", nativeValue) ' EXPECT: FBL-FMT-007
    printf("%lld", nativeValue)
    printf("%I64d", nativeValue)
    printf("%zd", nativeValue)
    printf("%td", nativeValue)
    printf("%d", cIntValue)
    printf("%f", fractionValue)
End Sub

' end of test_c_format_win64.bas
