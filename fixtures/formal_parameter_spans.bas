' Project: fb-linter declaration presentation tests
' File: formal_parameter_spans.bas
' Purpose: Join root and included formal spans without parsing a parameter list.
' Responsibilities: Physical root sites and included declaration ownership.
' This file intentionally does NOT alter the semantic compiler.
#Include Once "formal_parameter_spans.bi"

Sub RootSpan(ByVal RootValue _ ' EXPECT-FORMAL: ByVal
    As Long)
    Print RootValue
End Sub

' end of formal_parameter_spans.bas
