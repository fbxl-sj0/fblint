' Project: fb-linter regression fixtures
' File: test_c_format_linux64.bas
' Purpose: Verify LP64 and GNU format grammar through a real Linux export.
' Responsibilities: Positional stars, long widths and supported extensions.
' This file intentionally does NOT claim native Linux execution on Windows.

#Lang "fb"
#Cmdline "-target linux -arch x86_64"
#Include Once "crt/stdio.bi"

Sub InspectLinuxFormats()
    Dim As Integer nativeValue = 5
    Dim As Long cIntValue = 3
    Dim As Double realValue = 1.5
    printf("%ld", cIntValue) ' EXPECT: FBL-FMT-007
    printf("%d", nativeValue) ' EXPECT: FBL-FMT-007
    printf("%Lf", realValue) ' EXPECT: FBL-FMT-007
    printf("%1$*2$d", cIntValue, nativeValue) ' EXPECT: FBL-FMT-007
    printf("%1$d %2$d", cIntValue) ' EXPECT: FBL-FMT-004
    printf("%1$d %d", cIntValue, cIntValue) ' EXPECT: FBL-FMT-006
    printf("%2$d", cIntValue, cIntValue) ' EXPECT: FBL-FMT-006
    printf("%q") ' EXPECT: FBL-FMT-005
    printf("%ld", nativeValue)
    printf("%qd", nativeValue)
    printf("%Ld", nativeValue)
    printf("%Zd", nativeValue)
    printf("%Id", cIntValue)
    printf("%b", cIntValue)
    printf("%w64d", nativeValue)
    printf("%wf16d", nativeValue)
    printf("%m")
    printf("%1$*2$d", cIntValue, cIntValue)
End Sub

' end of test_c_format_linux64.bas
