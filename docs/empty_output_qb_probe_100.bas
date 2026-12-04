' Project: fb-linter native empty-output audit
' File: empty_output_qb_probe_100.bas
' Purpose: Diagnose the actual QB output syntax accepted by the fixed compiler.
' Responsibilities: Byte/file/printer newline-only controls and wide syntax.
' This file intentionally does NOT execute output or change compiler grammar.
#Lang "qb"
Print ""
? ""
Print #1, ""
Print #1,
LPrint ""
LPrint __WStr("")
LPrint "";
LPrint Using "&"; ""
' end of empty_output_qb_probe_100.bas
