' Project: fb-linter native empty-output audit
' File: empty_output_shadow_probe_100.bas
' Purpose: Establish valid keyword-shadowing syntax before test repair.
' Responsibilities: Native macro recognition and source procedure ownership.
' This file intentionally does NOT execute a procedure or change FBC.
Sub sink(ByRef text As String)
End Sub
#Undef Print
#Define Print sink
Print ""
' end of empty_output_shadow_probe_100.bas
