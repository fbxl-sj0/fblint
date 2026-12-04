' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_suspicious_clear_usage.bas
'
' Purpose:
'
'     Cover compiler-valued arguments to FreeBASIC's Clear memory
'     procedure without treating ordinary byte patterns as mistakes.
'
' Responsibilities:
'
'     - detect a compiler-valued zero byte count
'     - offer positive fill truncation as an opt-in review warning
'     - retain safe byte patterns and include computed values
'
' This file intentionally does NOT contain:
'
'     - compiler-side semantic-model implementation
'     - runtime-dependent memory behavior

#lang "fb"

Const fillValue As Long = 256
Dim As UByte clearBytes(0 To 11)
Dim As String sourceText = "Clear clearBytes(0), 8, 0"

Clear clearBytes(0), 256, 1 ' EXPECT: FBL-PTR-028
Clear clearBytes(1), 15, 0 ' EXPECT: FBL-PTR-027
Clear clearBytes(2), , 0 ' EXPECT: FBL-PTR-027
Clear clearBytes(3), 0, (0) ' EXPECT: FBL-PTR-027
Clear(clearBytes(4), &H100, 1) ' EXPECT: FBL-PTR-028
Clear clearBytes(5), 65536, 1 ' EXPECT: FBL-PTR-028

Clear clearBytes(6), 255, 1
Clear clearBytes(7), -1, 1
Clear clearBytes(8), 256 - 1, 1
Clear clearBytes(9), 0, 1
Clear clearBytes(10), fillValue, 1 ' EXPECT: FBL-PTR-028
Clear clearBytes(11), 256, 1: Print sourceText ' EXPECT: FBL-PTR-028
' Clear clearBytes(0), 256, 0

' end of test_suspicious_clear_usage.bas
