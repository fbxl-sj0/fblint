' Project: fb-linter regression fixtures
' File: test_c_format_includes.bas
' Purpose: Compile included formatter bodies through a real root module.
' Responsibilities: Root ownership and same-spelled non-CRT counterexamples.
' This file intentionally does NOT execute malformed formatter calls.

#Lang "fb"
#Include Once "formatter_body.bi"

Namespace LocalFormatter
    Function printf(ByRef formatValue As String, ByVal itemValue As Double) As Long
        Return Len(formatValue) + Clng(itemValue)
    End Function
End Namespace

Dim As Long ignoredResult = LocalFormatter.printf("%Q", 2.5)
' end of test_c_format_includes.bas
