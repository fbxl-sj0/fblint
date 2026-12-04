' Project: fb-linter empty conditional qualification
' File: test_empty_if_pairs.bas
' Purpose: Isolate repeated empty-body publication from macro handling.
' Responsibilities: Two independent parser-owned direct empty IFs.
' This file intentionally does NOT execute the conditions.
#lang "fb"
' EMPTY: If
If 1 Then
End If
' EMPTY: If
If 0 Then
End If
' end of test_empty_if_pairs.bas
