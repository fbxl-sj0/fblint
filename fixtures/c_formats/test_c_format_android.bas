' Project: fb-linter regression fixtures
' File: test_c_format_android.bas
' Purpose: Check Bionic formatter extensions and its forbidden count directive.
' Responsibilities: Errno text, BSD-width aliases and explicit %n rejection.
' This file intentionally does NOT claim native Android execution on Windows.

#Lang "fb"
#Cmdline "-target android -arch x86_64"
#Include Once "crt/stdio.bi"

Sub InspectAndroidFormats()
    Dim As Integer nativeValue = 5
    Dim As Long exactValue = 3
    printf("%m")
    printf("%m %D %O %U", nativeValue, nativeValue, nativeValue)
    printf("%D", exactValue) ' EXPECT: FBL-FMT-007
    printf("%n", @exactValue) ' EXPECT: FBL-FMT-006
    printf("%b %w64d", exactValue, nativeValue)
End Sub

' end of test_c_format_android.bas
