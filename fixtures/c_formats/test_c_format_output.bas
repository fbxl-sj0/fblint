' Project: fb-linter regression fixtures
' File: test_c_format_output.bas
' Purpose: Observe valid promoted C varargs through native execution.
' Responsibilities: Integer, float, string and width/precision formatting.
' This file intentionally does NOT execute invalid formats or %n.

#Lang "fb"
#Include Once "crt/stdio.bi"

Dim As Byte smallValue = 7
Dim As Single realValue = 1.5
Dim As String textValue = "ok"
Dim As Long widthValue = 3
Dim As Long precisionValue = 1
printf(!"%d %.1f %s %*.*f\n", smallValue, realValue, textValue, widthValue, precisionValue, realValue)
' end of test_c_format_output.bas
