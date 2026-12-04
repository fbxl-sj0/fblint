' Project: fb-linter original literal regressions
' File: raw-regex-quiet.bas
' Purpose: Keep written literal boundaries distinct from folded values.
' Responsibilities: Exact native sites and intentional quiet controls.
' This file intentionally does NOT execute observed code.
#lang "fb"

Declare Function PatternCompiler Cdecl Alias "regcomp" (ByVal context As Any Ptr, ByRef pattern As Const ZString, ByVal flags As Long) As Long
Sub Observe()
 Const named_pattern = !"named"
 PatternCompiler(0, named_pattern, 0)
 PatternCompiler(0, "plain", 0)
End Sub

' end of raw-regex-quiet.bas
