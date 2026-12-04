' Project: fb-linter regression fixtures
' File: test_c_format_bsd.bas
' Purpose: Check FreeBSD format extensions without treating them as invalid.
' Responsibilities: Errno text, long-width D/O/U and C23 width forms.
' This file intentionally does NOT claim native BSD execution on Windows.

#Lang "fb"
#Cmdline "-target freebsd -arch x86_64"
#Include Once "crt/stdio.bi"

Sub InspectBsdFormats()
    Dim As Integer nativeValue = 5
    Dim As Long exactValue = 3
    printf("%m")
    printf("%m %D %O %U", nativeValue, nativeValue, nativeValue)
    printf("%D", exactValue) ' EXPECT: FBL-FMT-007
    printf("%b %w64d", exactValue, nativeValue)
    printf("%wf16d", nativeValue)
End Sub

' end of test_c_format_bsd.bas
