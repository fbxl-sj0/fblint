' Project: fb-linter native string-width regression
' File: width-smoke.bas
' Purpose: Exercise constant WCHR payloads which the compiler leaves as calls.
' Responsibilities: Target-width queries and C terminator-aware key casing.
' This file intentionally does NOT run or link environment operations.
#lang "fb"
Declare Function read_wide Cdecl Alias "_wgetenv" (ByVal As Const WString Ptr) As WString Ptr
Sub CheckWideKeys()
    Dim As WString Ptr pointer_value
    pointer_value = read_wide(WChr(108, 111, 119, 0, 65))
    pointer_value = read_wide(WChr(80, 65, 84, 72, 0, 108))
End Sub
' end of width-smoke.bas
