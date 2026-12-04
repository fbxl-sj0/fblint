' Project: fb-linter native empty-output preparation
' File: empty_output_native_probe_099.bas
' Purpose: Inspect compiler value and statement relationships before new policy.
' Responsibilities: Literal, folded, expanded and nonconstant output controls.
' This file intentionally does NOT execute output or qualify FBL-IO-019.

Print ""
? ""
If 0 Then Print ((""))
Print #0, ""
Print #1, ""
Print "";
Print ""; ""
#Define EmptyOutput Print ""
EmptyOutput
Dim As String unknown_value = ""
Print unknown_value
Print String(0, 65)

' end of empty_output_native_probe_099.bas
