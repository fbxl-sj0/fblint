' Project: fb-linter native empty-output audit
' File: empty_output_native_probe_100.bas
' Purpose: Prove literal pools, output masks and native newline-only syntax.
' Responsibilities: Empty byte/wide literals, file output and negative controls.
' This file intentionally does NOT execute output or infer mutable values.

#Define OnlyMacro Print ""
OnlyMacro
Print #1,
Print #FreeFile(), ""
Print !""
Print $""
Print "" & ""
Const empty_value = ""
Print empty_value
Print WStr("")
Print WStr(""); WStr("")
Print ""; WStr("")
Print ""; ""
Print "",
Print ""; Spc(1);
Print Tab(1); ""
Print Using "&"; ""
Write ""
Dim As String mutable_value = ""
Print mutable_value
Print String(0, 65)
Print !"\0"

' end of empty_output_native_probe_100.bas
