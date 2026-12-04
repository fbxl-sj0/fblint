'' Regression fixture for FBL-BOOL-006 parenthesized negation recognition.

#lang "fb"

Dim As Integer value = 0

If Not (value = 1) Then
    value = 1
End If
